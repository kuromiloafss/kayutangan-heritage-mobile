import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/entities/order.dart';

/// Komunikasi tiket/pesanan ke backend utama. Semua endpoint (kecuali
/// harga) memerlukan token; `user_id` diambil server dari token.
class TicketRemoteDataSource {
  final ApiClient _client;

  const TicketRemoteDataSource(this._client);

  Future<Map<String, dynamic>> purchaseInfo() async =>
      ApiResponse.object(await _client.get(ApiEndpoints.ticketPrices));

  Future<Map<String, dynamic>> createOrder(OrderRequest request) async => ApiResponse.object(
    await _client.post(
      ApiEndpoints.buyTicket,
      body: {
        'nama_pengunjung': request.visitorName,
        'tanggal_kunjungan': Formatters.apiDate(request.visitDate),
        'waktu_kunjungan': request.visitTime,
        // kategori_pengunjung sengaja tidak dikirim: ditentukan server.
      },
    ),
  );

  Future<Map<String, dynamic>> order(String code) async =>
      ApiResponse.object(await _client.get(ApiEndpoints.order(code)));

  Future<Map<String, dynamic>> pay(String code, String method) async =>
      ApiResponse.object(await _client.post(ApiEndpoints.payOrder(code), body: {'metode': method}));

  Future<Map<String, dynamic>> orderStatus(String code) async =>
      ApiResponse.object(await _client.get(ApiEndpoints.orderStatus(code)));

  Future<Map<String, dynamic>> cancel(String code) async =>
      ApiResponse.object(await _client.post(ApiEndpoints.cancelOrder(code)));

  Future<List<Map<String, dynamic>>> myOrders() async =>
      ApiResponse.list(await _client.get(ApiEndpoints.myOrders));

  Future<List<Map<String, dynamic>>> myTickets() async =>
      ApiResponse.list(await _client.get(ApiEndpoints.myTickets));

  Future<Map<String, dynamic>> mapAccess() async =>
      ApiResponse.object(await _client.get(ApiEndpoints.mapAccess));

  Future<Map<String, dynamic>> ticket(String ticketCode) async =>
      ApiResponse.object(await _client.get(ApiEndpoints.ticket(ticketCode)));
}
