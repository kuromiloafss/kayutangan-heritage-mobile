/// Nama route terpusat.
class AppRoutes {
  const AppRoutes._();

  static const splash = '/';
  static const welcome = '/welcome';
  static const login = '/login';
  static const register = '/register';
  static const home = '/home';
  static const categoryPlaces = '/category';
  static const placeDetail = '/place';
  static const orderSummary = '/ticket/summary';
  static const paymentMethod = '/ticket/method';
  static const payment = '/ticket/payment';
  static const paymentSuccess = '/ticket/success';
  static const myTickets = '/tickets';
  static const ticketDetail = '/tickets/detail';
  static const accountInfo = '/account/info';
  static const editAccount = '/account/edit';
  static const settings = '/settings';
  static const adminPlacePhoto = '/admin/place-photo';

  /// Route yang boleh dibuka tanpa login.
  static const publicRoutes = {splash, welcome, login, register};

  /// Route khusus admin.
  static const adminRoutes = {adminPlacePhoto};
}

class CategoryPlacesArgs {
  final String categoryId;
  final String title;

  const CategoryPlacesArgs({required this.categoryId, required this.title});
}

class PlaceDetailArgs {
  final String placeId;
  final String? categoryTitle;

  const PlaceDetailArgs({required this.placeId, this.categoryTitle});
}

/// Bukti pembelian untuk sebuah nomor transaksi. [justPaid] = dibuka tepat
/// setelah pembayaran terverifikasi (animasi perayaan).
class ReceiptArgs {
  final String orderCode;
  final bool justPaid;

  const ReceiptArgs({required this.orderCode, this.justPaid = false});
}
