/// Daftar endpoint REST API backend utama (`backend-utama`).
///
/// Kontrak lengkap (request/response/akses) ada di `backend-utama/README.md`.
/// Semua path relatif terhadap `API_BASE_URL` (contoh `http://10.0.2.2:3000/api`).
class ApiEndpoints {
  const ApiEndpoints._();

  static String _seg(String value) => Uri.encodeComponent(value);

  // Auth & profil
  static const login = '/auth/login';
  static const register = '/auth/register';
  static const me = '/auth/me';
  static const profile = '/users/me';
  static const changePassword = '/users/me/kata-sandi';

  // Katalog
  static const categories = '/kategori';
  static String placesByCategory(String categoryId) =>
      '/kategori/${_seg(categoryId)}/tempat';
  static const places = '/tempat';
  static String place(String placeId) => '/tempat/${_seg(placeId)}';
  static String placeReviews(String placeId) =>
      '/tempat/${_seg(placeId)}/ulasan';
  static const reviews = '/ulasan';
  static String review(String reviewId) => '/ulasan/${_seg(reviewId)}';

  // Pencarian peta: tempat resmi (q = nama/kategori) & lokasi umum (Geoapify)
  static const nearbyPlaces = '/tempat/terdekat';
  static const searchLocation = '/lokasi/cari';

  // Routing mengikuti jalan (backend → OSRM/Geoapify)
  static const routing = '/routing';

  // Tiket, pesanan & pembayaran payment gateway (status diverifikasi backend)
  static const ticketPrices = '/tiket/harga';
  static const buyTicket = '/tiket/beli';
  static const myTickets = '/tiket/saya';
  static String ticket(String ticketCode) => '/tiket/${_seg(ticketCode)}';
  static const myOrders = '/pesanan/saya';
  static String order(String orderCode) => '/pesanan/${_seg(orderCode)}';
  static String orderStatus(String orderCode) => '/pesanan/${_seg(orderCode)}/status';
  static String payOrder(String orderCode) => '/pesanan/${_seg(orderCode)}/bayar';
  static String cancelOrder(String orderCode) => '/pesanan/${_seg(orderCode)}/batal';
  static const mapAccess = '/tiket/cek-akses';

  // Rekomendasi AI (backend meneruskan ke AI Service di sisi server)
  static const nearbyRecommendation = '/ai/rekomendasi-terdekat';

  // Perangkat FCM
  static const devices = '/devices';
  static String device(String token) => '/devices/${_seg(token)}';

  // Admin
  static String adminPlacePhoto(String placeId) =>
      '/admin/tempat/${_seg(placeId)}/foto';
}
