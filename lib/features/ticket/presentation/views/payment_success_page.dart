import 'dart:math';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/purchase_info.dart';
import '../components/ticket_widgets.dart';
import '../viewmodels/ticket_view_model.dart';
import 'order_summary_page.dart' show OrderStatusText;

/// Bukti pembelian (struk) untuk satu nomor transaksi. Data selalu diambil
/// dari backend; struk hanya tampil bila pembayaran sudah terverifikasi.
class PaymentSuccessPage extends StatefulWidget {
  final ReceiptArgs args;

  const PaymentSuccessPage({super.key, required this.args});

  @override
  State<PaymentSuccessPage> createState() => _PaymentSuccessPageState();
}

class _PaymentSuccessPageState extends State<PaymentSuccessPage> {
  late final TicketViewModel _vm = context.deps.ticketViewModel;
  late final ConfettiController _confettiController = ConfettiController(duration: const Duration(seconds: 3));
  OrderStatusResult? _result;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final result = await _vm.cekStatus(widget.args.orderCode);
    if (!mounted) return;
    // Tiket baru terbit -> menu Maps bisa terbuka (dicek ulang ke server).
    if (result?.ticket != null) context.deps.mapAccessViewModel.refresh();
    setState(() {
      _result = result;
      _loading = false;
    });
    if (widget.args.justPaid && result != null && result.order.isPaid) _confettiController.play();
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  void _openMyTickets() {
    Navigator.pushNamedAndRemoveUntil(
      context,
      AppRoutes.myTickets,
      (route) => route.settings.name == AppRoutes.home || route.isFirst,
    );
  }

  void _openTicket(String code) {
    Navigator.pushNamed(context, AppRoutes.ticketDetail, arguments: code);
  }

  void _openMaps() {
    context.deps.homeTab.value = HomeTab.map;
    Navigator.popUntil(context, (route) => route.settings.name == AppRoutes.home || route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Setelah bayar, kembali langsung ke Tiket Saya (bukan ke halaman pembayaran).
      canPop: !widget.args.justPaid,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _openMyTickets();
      },
      child: Scaffold(
        appBar: widget.args.justPaid ? null : AppBar(title: Text(AppLanguage.t('Bukti Pembelian', 'Purchase Receipt'))),
        body: Stack(
          children: [
            PatternBackground(
              child: SafeArea(child: _buildBody()),
            ),
            Align(
              alignment: Alignment.topCenter,
              child: ConfettiWidget(
                confettiController: _confettiController,
                blastDirection: pi / 2,
                maxBlastForce: 8,
                minBlastForce: 2,
                emissionFrequency: 0.05,
                numberOfParticles: 25,
                gravity: 0.2,
                colors: const [Color(0xFF5B7843), AppColors.primaryDark, AppColors.star, Colors.orange, Colors.lightGreen],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) return const LoadingStateView();
    final result = _result;
    if (result == null) return ErrorStateView(message: _vm.errorMessage ?? '', onRetry: _load);
    final order = result.order;
    final ticket = result.ticket;
    // Tidak ada bukti pembelian sebelum transaksi benar-benar berhasil.
    if (!order.isPaid || ticket == null) {
      return EmptyStateView(
        icon: Icons.receipt_long_outlined,
        title: AppLanguage.t('Belum ada bukti pembelian', 'No receipt yet'),
        message: '${OrderStatusText.of(order.status)}. ${order.statusMessage}',
        actionLabel: AppLanguage.t('Cek lagi', 'Check again'),
        onAction: _load,
      );
    }
    final paidAt = order.payment?.paidAt ?? order.paidAt;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.xl),
        child: Column(
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: AppColors.primaryDark),
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 42),
            ),
            const SizedBox(height: 22),
            Text(AppLanguage.t('Pembayaran Berhasil!', 'Payment Successful!'), style: AppTextStyles.heading),
            const SizedBox(height: AppSpacing.sm),
            Text(
              AppLanguage.t(
                'Tiket Anda sudah terbit.\nTunjukkan QR saat memasuki area.',
                'Your ticket has been issued.\nShow the QR when entering the area.',
              ),
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12, color: Color(0xFF6B6B6B), height: 1.45),
            ),
            const SizedBox(height: 20),
            if (ticket.canShowQr) ...[
              TicketQrBox(data: ticket.qrData, size: 170),
              const SizedBox(height: 6),
              Text(ticket.ticketCode, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, letterSpacing: 1)),
              const SizedBox(height: 20),
            ],
            Container(
              key: const Key('bukti-pembelian'),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFEBEBEB)),
                boxShadow: [BoxShadow(color: AppColors.shadow(0.04), blurRadius: 16, offset: const Offset(0, 4))],
              ),
              child: Column(
                children: [
                  _DetailRow(icon: Icons.receipt_long_outlined, label: AppLanguage.t('Nomor Transaksi', 'Transaction No.'), value: order.code),
                  _DetailRow(icon: Icons.confirmation_num_outlined, label: AppLanguage.t('Kode Tiket', 'Ticket Code'), value: ticket.ticketCode),
                  _DetailRow(icon: Icons.person_outline_rounded, label: AppLanguage.t('Nama Pemesan', 'Booked By'), value: order.visitorName),
                  _DetailRow(icon: Icons.calendar_today_outlined, label: AppLanguage.t('Tanggal Kunjungan', 'Visit Date'), value: Formatters.date(order.visitDate)),
                  _DetailRow(icon: Icons.schedule_rounded, label: AppLanguage.t('Jam Kunjungan', 'Visiting Hours'), value: visitHoursText(order.visitHours)),
                  _DetailRow(icon: Icons.grid_view_rounded,
                    label: AppLanguage.t('Jenis Tiket', 'Ticket Type'),
                    value: TicketTypeText.of(order.category),
                  ),
                  _DetailRow(icon: Icons.payments_outlined, label: AppLanguage.t('Total Pembayaran', 'Total Payment'), value: Formatters.currency(order.totalPrice)),
                  _DetailRow(icon: Icons.account_balance_wallet_outlined,
                    label: AppLanguage.t('Metode Pembayaran', 'Payment Method'),
                    value: order.payment?.methodLabel ?? ticket.paymentMethod ?? '-',
                  ),
                  _DetailRow(icon: Icons.access_time_rounded,
                    label: AppLanguage.t('Waktu Pembayaran', 'Payment Time'),
                    value: paidAt == null ? '-' : '${Formatters.wibDateTime(paidAt)} WIB',
                  ),
                  _DetailRow(icon: Icons.verified_outlined,
                    label: AppLanguage.t('Status Pembayaran', 'Payment Status'),
                    value: OrderStatusText.of(order.status),
                    isLast: true,
                  ),
                ],
              ),
            ),
            const SizedBox(height: AppSpacing.xxxl),
            AppButton(
              key: const Key('btn-lihat-tiket'),
              text: AppLanguage.t('Lihat Tiket', 'View Ticket'),
              icon: Icons.confirmation_num_outlined,
              onPressed: () => _openTicket(ticket.ticketCode),
            ),
            const SizedBox(height: AppSpacing.md),
            AppButton(
              key: const Key('btn-buka-maps'),
              text: AppLanguage.t('Buka Maps', 'Open Maps'),
              icon: Icons.map_outlined,
              variant: AppButtonVariant.outline,
              onPressed: _openMaps,
            ),
            const SizedBox(height: 70),
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool isLast;

  const _DetailRow({required this.icon, required this.label, required this.value, this.isLast = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 14),
      child: Row(
        children: [
          Icon(icon, size: 24, color: const Color(0xFF2E2E2E)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF888888))),
                const SizedBox(height: 2),
                Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
