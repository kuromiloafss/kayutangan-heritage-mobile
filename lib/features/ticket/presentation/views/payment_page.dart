import 'dart:async';

import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';
import '../components/payment_instruction_card.dart';
import '../viewmodels/ticket_view_model.dart';

/// Menunggu pembayaran payment gateway. Status HANYA diambil dari backend (yang
/// memverifikasi webhook / Check Status API payment gateway) — kembali dari halaman
/// payment gateway tidak dianggap bukti pembayaran.
class PaymentPage extends StatefulWidget {
  final Order order;

  /// Jeda polling status ke backend.
  static Duration pollInterval = const Duration(seconds: 5);

  const PaymentPage({super.key, required this.order});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> with WidgetsBindingObserver {
  late final TicketViewModel _vm = context.deps.ticketViewModel;
  final ValueNotifier<Duration> _remaining = ValueNotifier(Duration.zero);
  Timer? _countdown;
  Timer? _poll;
  bool _finished = false;

  Order get _order => _vm.pesananSaatIni?.code == widget.order.code ? _vm.pesananSaatIni! : widget.order;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _tick();
    _countdown = Timer.periodic(const Duration(seconds: 1), (_) => _tick());
    _poll = Timer.periodic(PaymentPage.pollInterval, (_) => _check(silent: true));
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _countdown?.cancel();
    _poll?.cancel();
    _remaining.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kembali dari aplikasi/browser pembayaran -> tanya status ke server.
    if (state == AppLifecycleState.resumed) _check(silent: true);
  }

  void _tick() {
    final deadline = _order.paymentDeadline;
    if (deadline == null) return;
    // Hitung mundur memakai perkiraan jam server, bukan jam perangkat.
    final left = deadline.difference(_vm.waktuServer);
    _remaining.value = left.isNegative ? Duration.zero : left;
  }

  Future<void> _check({bool silent = false}) async {
    if (_finished) return;
    final result = await _vm.cekStatus(widget.order.code, silent: silent);
    if (!mounted || _finished) return;
    if (result == null) {
      if (!silent) AppSnackbar.error(context, _vm.errorMessage ?? '');
      return;
    }
    final order = result.order;
    if (order.isPaid && result.ticket != null) {
      _finish();
      Navigator.pushReplacementNamed(
        context,
        AppRoutes.paymentSuccess,
        arguments: ReceiptArgs(orderCode: order.code, justPaid: true),
      );
      return;
    }
    if (order.isFinalFailure) {
      _finish();
      await _showEnded(order);
      return;
    }
    if (!silent) {
      AppSnackbar.info(
        context,
        order.status == OrderStatus.failed
            ? AppLanguage.t('Pembayaran gagal. Silakan pilih metode lain.', 'Payment failed. Please choose another method.')
            : AppLanguage.t(
                'Pembayaran belum diterima. Selesaikan pembayaran di halaman pembayaran.',
                'Payment not received yet. Complete it on the payment page.',
              ),
      );
    }
    setState(() {});
  }

  void _finish() {
    _finished = true;
    _countdown?.cancel();
    _poll?.cancel();
  }

  Future<void> _showEnded(Order order) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(
          order.status == OrderStatus.expired
              ? AppLanguage.t('Waktu Pembayaran Habis', 'Payment Time Expired')
              : AppLanguage.t('Pesanan Dibatalkan', 'Order Cancelled'),
        ),
        content: Text(order.statusMessage),
        actions: [TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('OK'))],
      ),
    );
    if (mounted) {
      Navigator.popUntil(context, (route) => route.settings.name == AppRoutes.home || route.isFirst);
    }
  }

  Future<void> _openPaymentPage() async {
    final url = _order.payment?.paymentUrl;
    if (url == null) return;
    final opened = await context.deps.externalLinkService.open(url);
    if (!opened && mounted) {
      AppSnackbar.error(context, AppLanguage.t('Halaman pembayaran tidak dapat dibuka.', 'Could not open the payment page.'));
    }
  }

  void _changeMethod() {
    _finish();
    Navigator.pushReplacementNamed(context, AppRoutes.paymentMethod, arguments: _order);
  }

  Future<void> _confirmLeave() async {
    final leave = await AppDialogs.confirm(
      context,
      title: AppLanguage.t('Tinggalkan Halaman?', 'Leave This Page?'),
      message: AppLanguage.t(
        'Pesanan tetap menunggu pembayaran hingga batas waktu. Status bisa dicek di Tiket Saya > Transaksi.',
        'The order stays pending until the deadline. Check its status in My Tickets > Transactions.',
      ),
      confirmLabel: AppLanguage.t('Tinggalkan', 'Leave'),
    );
    if (leave && mounted) {
      _finish();
      Navigator.pop(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _finished,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(AppLanguage.t('Pembayaran', 'Payment'))),
        body: PatternBackground(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final order = _order;
                final payment = order.payment;
                final failed = order.status == OrderStatus.failed;
                final instruction = failed ? null : payment?.instruction;
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ValueListenableBuilder<Duration>(
                        valueListenable: _remaining,
                        builder: (context, remaining, _) => _CountdownBanner(remaining: remaining),
                      ),
                      const SizedBox(height: AppSpacing.xl),
                      Container(
                        padding: const EdgeInsets.all(18),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            Icon(
                              failed ? Icons.error_outline_rounded : Icons.hourglass_top_rounded,
                              size: 56,
                              color: failed ? AppColors.danger : AppColors.primaryDark,
                            ),
                            const SizedBox(height: 12),
                            Text(
                              key: const Key('status-pembayaran'),
                              failed
                                  ? AppLanguage.t('Pembayaran Gagal', 'Payment Failed')
                                  : AppLanguage.t('Menunggu Pembayaran', 'Awaiting Payment'),
                              style: AppTextStyles.heading,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              failed
                                  ? AppLanguage.t('Silakan pilih metode pembayaran lain.', 'Please choose another payment method.')
                                  : instruction != null
                                  ? AppLanguage.t(
                                      'Bayar ${payment?.methodLabel ?? ''} sesuai instruksi di bawah. Tiket terbit otomatis setelah pembayaran terverifikasi server.',
                                      'Pay with ${payment?.methodLabel ?? ''} using the instructions below. Your ticket is issued automatically once the server verifies it.',
                                    )
                                  : AppLanguage.t(
                                      'Selesaikan pembayaran ${payment?.methodLabel ?? ''} di halaman pembayaran. Tiket terbit otomatis setelah pembayaran terverifikasi.',
                                      'Complete the ${payment?.methodLabel ?? ''} payment on the payment page. Your ticket is issued automatically once verified.',
                                    ),
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, color: AppColors.textBody, height: 1.45),
                            ),
                            const SizedBox(height: 16),
                            _Row(AppLanguage.t('Kode Order', 'Order Code'), order.code),
                            _Row(AppLanguage.t('Metode', 'Method'), payment?.methodLabel ?? '-'),
                            _Row(AppLanguage.t('Total Pembayaran', 'Total Payment'), Formatters.currency(order.totalPrice)),
                          ],
                        ),
                      ),
                      if (instruction != null) ...[
                        const SizedBox(height: AppSpacing.md),
                        PaymentInstructionCard(
                          instruction: instruction,
                          amount: payment?.amount ?? order.totalPrice,
                          openLink: context.deps.externalLinkService.open,
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xl),
                      if (!failed && payment?.paymentUrl != null) ...[
                        AppButton(
                          key: const Key('btn-buka-pembayaran'),
                          text: AppLanguage.t('Buka Halaman Pembayaran', 'Open Payment Page'),
                          icon: Icons.open_in_new_rounded,
                          onPressed: _openPaymentPage,
                        ),
                        const SizedBox(height: AppSpacing.md),
                      ],
                      AppButton(
                        key: const Key('btn-cek-status'),
                        text: AppLanguage.t('Cek Status Pembayaran', 'Check Payment Status'),
                        variant: failed ? AppButtonVariant.outline : AppButtonVariant.primary,
                        isLoading: _vm.isCheckingStatus,
                        onPressed: () => _check(),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        text: AppLanguage.t('Ganti Metode Pembayaran', 'Change Payment Method'),
                        variant: AppButtonVariant.outline,
                        onPressed: order.canPay ? _changeMethod : null,
                      ),
                      const SizedBox(height: 90),
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}

class _Row extends StatelessWidget {
  final String label;
  final String value;

  const _Row(this.label, this.value);

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label, style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B)))),
        Text(value, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
      ],
    ),
  );
}

class _CountdownBanner extends StatelessWidget {
  final Duration remaining;

  const _CountdownBanner({required this.remaining});

  @override
  Widget build(BuildContext context) {
    final minutes = remaining.inMinutes.toString().padLeft(2, '0');
    final seconds = (remaining.inSeconds % 60).toString().padLeft(2, '0');
    return Semantics(
      label: AppLanguage.t('Sisa waktu $minutes menit $seconds detik', '$minutes minutes $seconds seconds remaining'),
      child: ExcludeSemantics(
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          decoration: BoxDecoration(color: AppColors.primarySurfaceAlt, borderRadius: BorderRadius.circular(18)),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.timer_outlined, size: 44, color: Color(0xFF2C391E)),
              const SizedBox(width: 18),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppLanguage.t('Selesaikan pembayaran dalam', 'Complete payment within'),
                    style: const TextStyle(fontSize: 11, color: AppColors.textBody),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '$minutes : $seconds',
                    style: const TextStyle(
                      fontSize: 26,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF222222),
                      letterSpacing: 1.5,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
