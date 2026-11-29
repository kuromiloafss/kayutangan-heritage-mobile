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
import '../components/ticket_widgets.dart';
import '../viewmodels/ticket_view_model.dart';

/// Detail pembelian sebelum memilih metode pembayaran. Fokus pada informasi
/// tiket (tanpa foto profil pengguna).
class OrderSummaryPage extends StatefulWidget {
  final Order order;

  const OrderSummaryPage({super.key, required this.order});

  @override
  State<OrderSummaryPage> createState() => _OrderSummaryPageState();
}

class _OrderSummaryPageState extends State<OrderSummaryPage> {
  late final TicketViewModel _vm = context.deps.ticketViewModel;

  Order get _order => _vm.pesananSaatIni?.code == widget.order.code ? _vm.pesananSaatIni! : widget.order;

  /// Kembali untuk mengubah pesanan: pesanan yang belum dibayar dibatalkan
  /// agar tidak menggantung, lalu kembali ke form (isian tetap ada).
  Future<void> _backToEdit() async {
    final order = _order;
    if (order.canPay) await _vm.batalkanPesanan(order);
    if (mounted) Navigator.pop(context);
  }

  void _chooseMethod() {
    Navigator.pushNamed(context, AppRoutes.paymentMethod, arguments: _order);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _backToEdit();
      },
      child: Scaffold(
        appBar: AppBar(title: Text(AppLanguage.t('Detail Pembelian', 'Purchase Details'))),
        body: PatternBackground(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final order = _order;
                return SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const TicketHeader(),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Column(
                          children: [
                            // 1 akun = 1 tiket per tanggal: tanpa jumlah, harga satuan & subtotal.
                            SummaryRow(AppLanguage.t('Kode Order', 'Order Code'), order.code),
                            SummaryRow(AppLanguage.t('Tanggal Kunjungan', 'Visit Date'), Formatters.date(order.visitDate)),
                            SummaryRow(AppLanguage.t('Jam Kunjungan', 'Visiting Hours'), visitHoursText(order.visitHours)),
                            SummaryRow(AppLanguage.t('Jenis Tiket', 'Ticket Type'), TicketTypeText.of(order.category)),
                            SummaryRow(
                              AppLanguage.t('Total Pembayaran', 'Total Payment'),
                              Formatters.currency(order.totalPrice),
                              emphasize: true,
                            ),
                            if (order.payment != null)
                              SummaryRow(AppLanguage.t('Metode Pembayaran', 'Payment Method'), order.payment!.methodLabel),
                            SummaryRow(
                              AppLanguage.t('Batas Waktu Pembayaran', 'Payment Deadline'),
                              order.paymentDeadline == null ? '-' : '${Formatters.wibDateTime(order.paymentDeadline!)} WIB',
                            ),
                            SummaryRow(
                              AppLanguage.t('Status Pembayaran', 'Payment Status'),
                              OrderStatusText.of(order.status),
                              isLast: true,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: AppSpacing.md),
                      Text(
                        AppLanguage.t(
                          'Tiket berlaku sepanjang tanggal kunjungan dan bisa dipakai keluar-masuk (re-entry) di hari yang sama.',
                          'The ticket is valid for the whole visit date, including re-entry on the same day.',
                        ),
                        style: const TextStyle(fontSize: 12, color: AppColors.textBody, height: 1.4),
                      ),
                      const SizedBox(height: 28),
                      AppButton(
                        key: const Key('btn-pilih-metode'),
                        text: AppLanguage.t('Pilih Metode Pembayaran', 'Choose Payment Method'),
                        trailingIcon: Icons.arrow_forward_rounded,
                        onPressed: order.canPay ? _chooseMethod : null,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      AppButton(
                        text: AppLanguage.t('Kembali (Ubah Pesanan)', 'Back (Edit Order)'),
                        variant: AppButtonVariant.outline,
                        isLoading: _vm.isCancelling,
                        onPressed: _backToEdit,
                      ),
                      if (!order.canPay && !order.isPaid) ...[
                        const SizedBox(height: AppSpacing.md),
                        Text(
                          order.statusMessage,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.danger, fontSize: 12),
                        ),
                      ],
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

/// Teks status pesanan yang mudah dibaca.
class OrderStatusText {
  const OrderStatusText._();

  static String of(OrderStatus status) => switch (status) {
    OrderStatus.awaitingPayment => AppLanguage.t('Menunggu Pembayaran', 'Awaiting Payment'),
    OrderStatus.paid => AppLanguage.t('Berhasil', 'Paid'),
    OrderStatus.failed => AppLanguage.t('Gagal', 'Failed'),
    OrderStatus.cancelled => AppLanguage.t('Dibatalkan', 'Cancelled'),
    OrderStatus.expired => AppLanguage.t('Kedaluwarsa', 'Expired'),
    OrderStatus.legacyAwaitingVerification => AppLanguage.t('Menunggu Verifikasi (sistem lama)', 'Awaiting verification (legacy)'),
  };
}

/// Pesan galat standar dari ViewModel.
void showTicketError(BuildContext context, TicketViewModel vm) =>
    AppSnackbar.error(context, vm.errorMessage ?? AppLanguage.t('Terjadi kesalahan.', 'Something went wrong.'));
