import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_feedback.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/purchase_info.dart';
import '../components/payment_method_logo.dart';
import '../viewmodels/ticket_view_model.dart';

/// Pilih metode pembayaran (metode yang aktif di akun payment gateway, dari server).
/// Setelah dipilih, backend membuat transaksi payment gateway dan aplikasi membuka
/// halaman pembayaran resmi payment gateway.
class PaymentMethodPage extends StatefulWidget {
  final Order order;

  const PaymentMethodPage({super.key, required this.order});

  @override
  State<PaymentMethodPage> createState() => _PaymentMethodPageState();
}

class _PaymentMethodPageState extends State<PaymentMethodPage> {
  late final TicketViewModel _vm = context.deps.ticketViewModel;
  String? _selected;

  @override
  void initState() {
    super.initState();
    _selected = widget.order.payment?.method;
    if (_vm.infoPembelian == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _vm.muatInfoPembelian());
    }
  }

  Future<void> _pay() async {
    final updated = await _vm.mulaiPembayaran(widget.order, _selected);
    if (!mounted) return;
    if (updated == null) {
      AppSnackbar.error(context, _vm.errorMessage ?? '');
      return;
    }
    // QRIS / VA: instruksi tampil di halaman Pembayaran (tanpa membuka browser).
    final url = updated.payment?.paymentUrl;
    final opened = url == null || await context.deps.externalLinkService.open(url);
    if (!mounted) return;
    if (!opened) {
      AppSnackbar.info(
        context,
        AppLanguage.t(
          'Halaman pembayaran tidak dapat dibuka otomatis. Tekan "Buka Halaman Pembayaran".',
          'Could not open the payment page automatically. Tap "Open Payment Page".',
        ),
      );
    }
    Navigator.pushReplacementNamed(context, AppRoutes.payment, arguments: updated);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLanguage.t('Metode Pembayaran', 'Payment Method'))),
      body: PatternBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final info = _vm.infoPembelian;
              if (info == null) {
                return _vm.infoError != null
                    ? ErrorStateView(message: _vm.infoError!, onRetry: _vm.muatInfoPembelian)
                    : const LoadingStateView();
              }
              if (!info.paymentAvailable || info.paymentMethods.isEmpty) {
                return ErrorStateView(
                  message: AppLanguage.t(
                    'Pembayaran online belum tersedia. Silakan coba lagi nanti.',
                    'Online payment is not available yet. Please try again later.',
                  ),
                  onRetry: _vm.muatInfoPembelian,
                );
              }
              return _buildList(info);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildList(PurchaseInfo info) {
    final groups = <String, List<PaymentMethod>>{};
    for (final m in info.paymentMethods) {
      groups.putIfAbsent(m.group, () => []).add(m);
    }
    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.md),
            children: [
              Container(
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: AppColors.primarySurfaceAlt,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(widget.order.code, style: const TextStyle(fontSize: 12, color: AppColors.textBody)),
                          const SizedBox(height: 2),
                          Text(
                            AppLanguage.t('Total Pembayaran', 'Total Payment'),
                            style: const TextStyle(fontSize: 12, color: AppColors.textBody),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      Formatters.currency(widget.order.totalPrice),
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              if (widget.order.status == OrderStatus.failed) ...[
                const SizedBox(height: AppSpacing.md),
                Text(
                  AppLanguage.t(
                    'Pembayaran sebelumnya gagal. Silakan pilih metode lain.',
                    'The previous payment failed. Please choose another method.',
                  ),
                  style: const TextStyle(color: AppColors.danger, fontSize: 12),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              RadioGroup<String>(
                groupValue: _selected,
                onChanged: (value) => setState(() => _selected = value),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final entry in groups.entries) ...[
                      Padding(
                        padding: const EdgeInsets.only(top: 8, bottom: 6),
                        child: Text(
                          entry.key,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                        ),
                      ),
                      for (final method in entry.value)
                        Card(
                          margin: const EdgeInsets.only(bottom: 8),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                            side: BorderSide(
                              color: _selected == method.code ? AppColors.primary : AppColors.border,
                              width: _selected == method.code ? 1.6 : 1,
                            ),
                          ),
                          child: RadioListTile<String>(
                            key: Key('metode-${method.code}'),
                            value: method.code,
                            title: Text(method.name, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                            secondary: PaymentMethodLogo(methodCode: method.code, group: method.group),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                AppLanguage.t(
                  'Pembayaran diproses oleh ${info.providerName}. Tiket terbit otomatis setelah pembayaran terverifikasi server.',
                  'Payments are processed by ${info.providerName}. Your ticket is issued automatically once the server verifies the payment.',
                ),
                style: const TextStyle(fontSize: 11, color: AppColors.textMuted, height: 1.4),
              ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(AppSpacing.page, 8, AppSpacing.page, 16),
            child: AppButton(
              key: const Key('btn-bayar'),
              text: AppLanguage.t('Bayar Sekarang', 'Pay Now'),
              icon: Icons.lock_outline_rounded,
              isLoading: _vm.isStartingPayment,
              onPressed: _selected == null ? null : _pay,
            ),
          ),
        ),
      ],
    );
  }
}
