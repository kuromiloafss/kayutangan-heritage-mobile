import 'package:flutter/material.dart';

import '../../../../core/components/pattern_background.dart';
import '../../../../core/components/state_views.dart';
import '../../../../core/constants/colors.dart';
import '../../../../core/di/app_dependencies.dart';
import '../../../../core/di/app_scope.dart';
import '../../../../core/localization/app_language.dart';
import '../../../../core/routing/app_routes.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/ticket.dart';
import '../components/ticket_widgets.dart';
import '../viewmodels/ticket_view_model.dart';
import 'order_summary_page.dart' show OrderStatusText;

/// Tiket Saya: aktif (QR tampil), sudah digunakan, kedaluwarsa/dibatalkan
/// (tanpa QR), dan riwayat transaksi (tidak pernah dihapus).
class MyTicketsPage extends StatefulWidget {
  const MyTicketsPage({super.key});

  @override
  State<MyTicketsPage> createState() => _MyTicketsPageState();
}

class _MyTicketsPageState extends State<MyTicketsPage> {
  late final TicketViewModel _vm = context.deps.ticketViewModel;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _vm.ambilDataTiketSaya());
  }

  void _openDetail(Ticket ticket) =>
      Navigator.pushNamed(context, AppRoutes.ticketDetail, arguments: ticket.ticketCode);

  void _openOrder(Order order) {
    if (order.isLegacy) return;
    if (order.isPaid) {
      Navigator.pushNamed(context, AppRoutes.paymentSuccess, arguments: ReceiptArgs(orderCode: order.code));
    } else if (order.canPay) {
      Navigator.pushNamed(context, AppRoutes.payment, arguments: order);
    }
  }

  void _goToBuyTicket() {
    context.deps.homeTab.value = HomeTab.ticket;
    Navigator.popUntil(context, (route) => route.settings.name == AppRoutes.home || route.isFirst);
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 4,
      child: Scaffold(
        appBar: AppBar(
          title: Text(AppLanguage.tr('my_tickets')),
          bottom: TabBar(
            isScrollable: true,
            tabAlignment: TabAlignment.start,
            tabs: [
              Tab(key: const Key('tab-aktif'), text: AppLanguage.t('Aktif', 'Active')),
              Tab(key: const Key('tab-digunakan'), text: AppLanguage.t('Digunakan', 'Used')),
              Tab(key: const Key('tab-kedaluwarsa'), text: AppLanguage.t('Kedaluwarsa', 'Expired')),
              Tab(key: const Key('tab-transaksi'), text: AppLanguage.t('Transaksi', 'Transactions')),
            ],
          ),
        ),
        body: PatternBackground(
          child: SafeArea(
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final empty = _vm.tiketSaya.isEmpty && _vm.riwayatTransaksi.isEmpty;
                if (_vm.isLoading && empty) return const LoadingStateView();
                if (_vm.hasError && empty) {
                  return ErrorStateView(message: _vm.errorMessage ?? '', onRetry: _vm.ambilDataTiketSaya);
                }
                return TabBarView(
                  children: [
                    _ticketList(
                      _vm.tiketAktif,
                      emptyTitle: AppLanguage.t('Tidak ada tiket aktif', 'No active tickets'),
                      emptyMessage: AppLanguage.t('Tiket yang sudah dibayar muncul di sini.', 'Paid tickets appear here.'),
                      showBuy: true,
                    ),
                    _ticketList(
                      _vm.tiketDigunakan,
                      emptyTitle: AppLanguage.t('Belum ada tiket yang digunakan', 'No used tickets'),
                      emptyMessage: AppLanguage.t('Tiket yang sudah dipakai berkunjung muncul di sini.', 'Tickets you have used appear here.'),
                    ),
                    _ticketList(
                      [..._vm.tiketKedaluwarsa, ..._vm.tiketDibatalkan],
                      emptyTitle: AppLanguage.t('Tidak ada tiket kedaluwarsa', 'No expired tickets'),
                      emptyMessage: AppLanguage.t(
                        'Tiket yang melewati tanggal kunjungan tanpa digunakan muncul di sini.',
                        'Tickets past their visit date without being used appear here.',
                      ),
                    ),
                    _orderList(),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _ticketList(List<Ticket> tickets, {required String emptyTitle, required String emptyMessage, bool showBuy = false}) {
    return RefreshIndicator(
      onRefresh: _vm.ambilDataTiketSaya,
      child: tickets.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.confirmation_num_outlined,
                  title: emptyTitle,
                  message: emptyMessage,
                  actionLabel: showBuy ? AppLanguage.t('Beli Tiket', 'Buy Ticket') : null,
                  onAction: showBuy ? _goToBuyTicket : null,
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.md),
              itemCount: tickets.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) => _TicketCard(ticket: tickets[i], onTap: () => _openDetail(tickets[i])),
            ),
    );
  }

  Widget _orderList() {
    final orders = _vm.riwayatTransaksi;
    return RefreshIndicator(
      onRefresh: _vm.ambilDataTiketSaya,
      child: orders.isEmpty
          ? ListView(
              children: [
                const SizedBox(height: 60),
                EmptyStateView(
                  icon: Icons.receipt_long_outlined,
                  title: AppLanguage.t('Belum ada transaksi', 'No transactions yet'),
                  message: AppLanguage.t('Riwayat pembelian akan muncul di sini.', 'Your purchase history will appear here.'),
                ),
              ],
            )
          : ListView.separated(
              padding: const EdgeInsets.symmetric(horizontal: AppSpacing.page, vertical: AppSpacing.md),
              itemCount: orders.length,
              separatorBuilder: (_, _) => const SizedBox(height: AppSpacing.md),
              itemBuilder: (context, i) => _OrderCard(order: orders[i], onTap: () => _openOrder(orders[i])),
            ),
    );
  }
}

class _TicketCard extends StatelessWidget {
  final Ticket ticket;
  final VoidCallback onTap;

  const _TicketCard({required this.ticket, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      key: Key('tiket-${ticket.ticketCode}'),
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              // QR hanya untuk tiket yang masih berlaku.
              if (ticket.canShowQr)
                TicketQrBox(data: ticket.qrData, size: 64)
              else
                Container(
                  width: 64,
                  height: 64,
                  decoration: const BoxDecoration(color: Color(0xFFF0F0F0), shape: BoxShape.circle),
                  child: const Icon(Icons.confirmation_num_outlined, color: AppColors.textBody),
                ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    usageBadgeFor(ticket),
                    const SizedBox(height: 6),
                    Text(
                      Formatters.date(ticket.visitDate),
                      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Color(0xFF222222)),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${ticket.ticketCode} · ${ticket.category}',
                      style: const TextStyle(fontSize: 11, color: Color(0xFF777777)),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded, color: Color(0xFF888888)),
            ],
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  final Order order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final (color, icon) = switch (order.status) {
      OrderStatus.paid => (TicketStatusColors.active, Icons.check_circle_outline_rounded),
      OrderStatus.awaitingPayment => (TicketStatusColors.pending, Icons.hourglass_top_rounded),
      OrderStatus.failed => (TicketStatusColors.expired, Icons.error_outline_rounded),
      OrderStatus.cancelled => (TicketStatusColors.cancelled, Icons.block_rounded),
      _ => (TicketStatusColors.used, Icons.history_rounded),
    };
    return Material(
      key: Key('transaksi-${order.code}'),
      color: AppColors.surfaceMuted,
      borderRadius: BorderRadius.circular(18),
      child: ListTile(
        onTap: order.isLegacy ? null : onTap,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: const BorderSide(color: AppColors.border),
        ),
        title: Text(order.code, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold)),
        subtitle: Text(
          '${Formatters.date(order.visitDate)} · ${Formatters.currency(order.totalPrice)}'
          '${order.payment != null ? ' · ${order.payment!.methodLabel}' : ''}',
          style: const TextStyle(fontSize: 11, color: Color(0xFF777777)),
        ),
        // Chip status yang sama dengan tab tiket (font & ukuran konsisten).
        trailing: TicketUsageBadge(label: OrderStatusText.of(order.status).toUpperCase(), icon: icon, color: color),
      ),
    );
  }
}
