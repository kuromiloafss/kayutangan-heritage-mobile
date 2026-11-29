import 'package:flutter/material.dart';

import '../../../../core/components/app_button.dart';
import '../../../../core/components/app_card.dart';
import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/ticket.dart';
import '../components/ticket_widgets.dart';
import '../viewmodels/ticket_view_model.dart';

/// Detail tiket. QR hanya tampil bila server memberikannya (tiket berlaku
/// hari ini / mendatang). Tiket kedaluwarsa tidak menampilkan QR lama.
class TicketDetailPage extends StatefulWidget {
  final String ticketCode;

  const TicketDetailPage({super.key, required this.ticketCode});

  @override
  State<TicketDetailPage> createState() => _TicketDetailPageState();
}

class _TicketDetailPageState extends State<TicketDetailPage> {
  late final TicketViewModel _vm = context.deps.ticketViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.ambilDetailTiket(widget.ticketCode));
  }

  void _openLocation() {
    // Lokasi tiket = kawasan Kayutangan: buka tab peta.
    context.deps.homeTab.value = HomeTab.map;
    Navigator.popUntil(context, (route) => route.settings.name == AppRoutes.home || route.isFirst);
  }

  void _openReceipt(String orderCode) {
    Navigator.pushNamed(context, AppRoutes.paymentSuccess, arguments: ReceiptArgs(orderCode: orderCode));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(AppLanguage.t('Detail Tiket', 'Ticket Details'))),
      body: PatternBackground(
        child: SafeArea(
          child: ListenableBuilder(
            listenable: _vm,
            builder: (context, _) {
              final ticket = _vm.tiketDetail;
              final matches = ticket?.ticketCode == widget.ticketCode;
              if (_vm.isLoadingDetail || (!matches && _vm.detailError == null)) {
                return const LoadingStateView();
              }
              if (!matches) {
                return ErrorStateView(
                  message: _vm.detailError ?? '',
                  onRetry: () => _vm.ambilDetailTiket(widget.ticketCode),
                );
              }
              return RefreshIndicator(
                onRefresh: () => _vm.ambilDetailTiket(widget.ticketCode),
                child: _buildContent(ticket!),
              );
            },
          ),
        ),
      ),
    );
  }

  String _qrCaption(Ticket ticket) {
    if (ticket.canShowQr) {
      return ticket.usage == TicketUsage.checkedIn
          ? AppLanguage.t('Sudah check-in hari ini.\nTunjukkan QR untuk masuk kembali.', 'Checked in today.\nShow the QR to re-enter.')
          : AppLanguage.t('Tunjukkan QR ini\nsaat memasuki area', 'Show this QR\nwhen entering');
    }
    return switch (ticket.usage) {
      TicketUsage.expired => AppLanguage.t('Tiket sudah melewati\ntanggal kunjungan', 'Ticket is past\nits visit date'),
      TicketUsage.cancelled => AppLanguage.t('Tiket dibatalkan', 'Ticket cancelled'),
      _ => AppLanguage.t('Tiket sudah digunakan', 'Ticket already used'),
    };
  }

  Widget _buildContent(Ticket ticket) {
    return ListView(
      padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 10),
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            boxShadow: [BoxShadow(color: AppColors.shadow(), blurRadius: 18, offset: const Offset(0, 4))],
          ),
          child: Column(
            children: [
              TicketHeader(trailing: usageBadgeFor(ticket)),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(22)),
                  border: Border.all(color: AppColors.border),
                ),
                child: Column(
                  children: [
                    if (ticket.canShowQr)
                      TicketQrBox(data: ticket.qrData, size: 200)
                    else
                      Container(
                        key: const Key('qr-tidak-tersedia'),
                        width: 200,
                        padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 12),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF5F5F5),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: const Color(0xFFE0E0E0)),
                        ),
                        child: Column(
                          children: [
                            const Icon(Icons.qr_code_2_rounded, size: 48, color: Color(0xFFBDBDBD)),
                            const SizedBox(height: 8),
                            Text(
                              ticket.usage == TicketUsage.expired ? 'EXPIRED' : AppLanguage.t('QR tidak tersedia', 'QR unavailable'),
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: ticket.usage == TicketUsage.expired ? AppColors.danger : AppColors.textBody,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      _qrCaption(ticket),
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 11, color: Color(0xFF757575), height: 1.3),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    Row(
                      children: [
                        Expanded(
                          child: TicketInfoRow(
                            icon: Icons.calendar_today_outlined,
                            title: AppLanguage.t('Tanggal Kunjungan', 'Visit Date'),
                            value: Formatters.date(ticket.visitDate),
                            // Jam kunjungan sesuai hari pada tanggal kunjungan (dari server).
                            subValue: AppLanguage.t('Jam kunjungan ${visitHoursText(ticket.visitHours)}', 'Visiting hours ${visitHoursText(ticket.visitHours)}'),
                          ),
                        ),
                        Expanded(
                          child: TicketInfoRow(
                            icon: Icons.location_on_outlined,
                            title: AppLanguage.t('Lokasi', 'Location'),
                            value: ticket.location,
                            subValue: ticket.subLocation,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 18),
        AppCard(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
          child: Column(
            children: [
              SummaryRow(AppLanguage.t('Kode Tiket', 'Ticket Code'), ticket.ticketCode),
              if (ticket.orderCode != null) SummaryRow(AppLanguage.t('Nomor Transaksi', 'Transaction No.'), ticket.orderCode!),
              SummaryRow(AppLanguage.t('Nama Pengunjung', 'Visitor Name'), ticket.visitorName),
              SummaryRow(AppLanguage.t('Jenis Tiket', 'Ticket Type'), TicketTypeText.of(ticket.category)),
              SummaryRow(AppLanguage.t('Total', 'Total'), Formatters.currency(ticket.totalPrice)),
              SummaryRow(
                AppLanguage.t('Check-in Pertama', 'First Check-in'),
                ticket.firstCheckIn == null ? '-' : '${Formatters.wibDateTime(ticket.firstCheckIn!)} WIB',
                isLast: true,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        if (ticket.orderCode != null) ...[
          AppButton(
            key: const Key('btn-bukti-pembelian'),
            text: AppLanguage.t('Lihat Bukti Pembelian', 'View Receipt'),
            icon: Icons.receipt_long_outlined,
            variant: AppButtonVariant.outline,
            onPressed: () => _openReceipt(ticket.orderCode!),
          ),
          const SizedBox(height: AppSpacing.md),
        ],
        AppButton(
          text: AppLanguage.t('Buka Maps', 'Open Maps'),
          icon: Icons.map_outlined,
          variant: AppButtonVariant.outline,
          onPressed: _openLocation,
        ),
        const SizedBox(height: 90),
      ],
    );
  }
}
