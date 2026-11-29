import '../../../../core/error/app_exception.dart';
import '../../domain/entities/map_access.dart';
import '../../domain/entities/order.dart';
import '../../domain/entities/purchase_info.dart';
import '../../domain/entities/ticket.dart';
import '../../domain/repositories/ticket_repository.dart';
import '../datasources/ticket_remote_datasource.dart';
import '../models/ticket_model.dart';

/// Repository tiket yang terhubung ke REST API. Server adalah sumber
/// kebenaran untuk harga, jam pembelian, status pembayaran, dan tiket.
class TicketRepositoryApi implements TicketRepository {
  final TicketRemoteDataSource _remote;
  PurchaseInfo? _info;

  TicketRepositoryApi({required this._remote});

  @override
  Future<PurchaseInfo> getPurchaseInfo({bool force = false}) async {
    if (!force && _info != null) return _info!;
    return _info = TicketModel.purchaseInfo(await _remote.purchaseInfo());
  }

  @override
  Future<int> getPricePerTicket(String category) async {
    final price = (await getPurchaseInfo()).prices[category];
    if (price == null) throw ArgumentError('Kategori pengunjung tidak valid.');
    return price;
  }

  @override
  Future<Order> createOrder(OrderRequest request) async =>
      TicketModel.order(await _remote.createOrder(request));

  @override
  Future<Order> getOrder(String orderCode) async => TicketModel.order(await _remote.order(orderCode));

  @override
  Future<Order> startPayment(String orderCode, String methodCode) async =>
      TicketModel.order(await _remote.pay(orderCode, methodCode));

  @override
  Future<OrderStatusResult> checkOrderStatus(String orderCode) async {
    final json = await _remote.orderStatus(orderCode);
    final ticket = json['tiket'];
    return OrderStatusResult(
      order: TicketModel.order(json),
      ticket: ticket is Map ? TicketModel.ticket(ticket.cast<String, dynamic>()) : null,
    );
  }

  @override
  Future<Order> cancelOrder(String orderCode) async => TicketModel.order(await _remote.cancel(orderCode));

  @override
  Future<List<Order>> getMyOrders() async =>
      List.unmodifiable((await _remote.myOrders()).map(TicketModel.order));

  @override
  Future<List<Ticket>> getMyTickets() async =>
      List.unmodifiable((await _remote.myTickets()).map(TicketModel.ticket));

  @override
  Future<Ticket?> getTicketByCode(String ticketCode) async {
    try {
      return TicketModel.ticket(await _remote.ticket(ticketCode));
    } on NotFoundException {
      return null;
    }
  }

  @override
  Future<MapAccess> checkMapAccess() async => TicketModel.mapAccess(await _remote.mapAccess());

  @override
  Future<void> clear() async => _info = null;
}

/// Mode tanpa backend (mock): pembelian tiket & pembayaran tidak tersedia —
/// tidak ada simulasi pembayaran.
class TicketRepositoryUnavailable implements TicketRepository {
  const TicketRepositoryUnavailable();

  Never _unavailable() => throw const FeatureUnavailableException(
    userMessage: 'Pembelian tiket memerlukan koneksi ke server.',
  );

  @override
  Future<PurchaseInfo> getPurchaseInfo({bool force = false}) async => _unavailable();
  @override
  Future<int> getPricePerTicket(String category) async => _unavailable();
  @override
  Future<Order> createOrder(OrderRequest request) async => _unavailable();
  @override
  Future<Order> getOrder(String orderCode) async => _unavailable();
  @override
  Future<Order> startPayment(String orderCode, String methodCode) async => _unavailable();
  @override
  Future<OrderStatusResult> checkOrderStatus(String orderCode) async => _unavailable();
  @override
  Future<Order> cancelOrder(String orderCode) async => _unavailable();
  @override
  Future<List<Order>> getMyOrders() async => const [];
  @override
  Future<List<Ticket>> getMyTickets() async => const [];
  @override
  Future<Ticket?> getTicketByCode(String ticketCode) async => null;
  /// Tanpa backend hak akses tidak bisa diverifikasi -> Maps terkunci.
  @override
  Future<MapAccess> checkMapAccess() async => MapAccess.denied;
  @override
  Future<void> clear() async {}
}
