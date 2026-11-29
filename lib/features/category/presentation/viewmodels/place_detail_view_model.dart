import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/foto_lampiran.dart';
import '../../domain/entities/place.dart';
import '../../domain/entities/review.dart';
import '../../domain/usecases/ambil_detail_place.dart';
import '../../domain/usecases/ambil_ulasan.dart';
import '../../domain/usecases/hapus_ulasan.dart';
import '../../domain/usecases/tambah_ulasan.dart';

/// State detail tempat & ulasan. Dibuat per halaman.
class PlaceDetailViewModel extends BaseViewModel {
  final AmbilDetailPlace _ambilDetailPlace;
  final AmbilUlasan _ambilUlasan;
  final TambahUlasan _tambahUlasan;
  final HapusUlasan? _hapusUlasan;

  Place? _place;
  String? _categoryOverride;
  List<Review> _reviews = const [];
  double _averageRating = 0;
  bool _isSubmittingReview = false;
  String? _placeId;

  PlaceDetailViewModel({
    required this._ambilDetailPlace,
    required this._ambilUlasan,
    required this._tambahUlasan,
    this._hapusUlasan,
  });

  /// ID akun yang login (untuk aksi hapus ulasan milik sendiri).
  String? currentUserId;

  bool canDelete(Review review) =>
      _hapusUlasan != null && HapusUlasan.bolehHapus(review, currentUserId);

  Place? get place => _place;
  String? get categoryOverride => _categoryOverride;
  List<Review> get reviews => _reviews;
  double get averageRating => _averageRating;
  bool get isSubmittingReview => _isSubmittingReview;

  Future<void> ambilDetail(String placeId, {String? categoryTitle}) async {
    _placeId = placeId;
    _categoryOverride = categoryTitle;
    final result = await runGuarded(() async {
      final place = await _ambilDetailPlace.execute(placeId: placeId);
      final summary = await _ambilUlasan.execute(
        placeId: placeId,
        initialRating: place.initialRating,
      );
      return (place: place, summary: summary);
    });
    if (result != null) {
      _place = result.place;
      _reviews = result.summary.reviews;
      _averageRating = result.summary.averageRating;
    }
    notifyListeners();
  }

  Future<void> retry() async {
    final id = _placeId;
    if (id != null) await ambilDetail(id, categoryTitle: _categoryOverride);
  }

  Future<bool> tambahUlasan({
    required String userName,
    required double rating,
    required String comment,
    List<FotoLampiran> photos = const [],
  }) async {
    final currentPlace = _place;
    if (currentPlace == null || _isSubmittingReview) return false;
    _isSubmittingReview = true;
    notifyListeners();
    final summary = await runGuarded(() async {
      await _tambahUlasan.execute(
        placeId: currentPlace.id,
        userName: userName,
        rating: rating,
        comment: comment,
        photos: photos,
      );
      return _ambilUlasan.execute(
        placeId: currentPlace.id,
        initialRating: currentPlace.initialRating,
      );
    }, trackStatus: false);
    _isSubmittingReview = false;
    if (summary != null) {
      _reviews = summary.reviews;
      _averageRating = summary.averageRating;
    }
    notifyListeners();
    return summary != null;
  }

  /// Hapus ulasan milik sendiri lalu muat ulang daftar & rata-rata.
  Future<bool> hapusUlasan(Review review) async {
    final currentPlace = _place;
    final hapus = _hapusUlasan;
    if (currentPlace == null || hapus == null) return false;
    final summary = await runGuarded(() async {
      await hapus.execute(review: review, currentUserId: currentUserId);
      return _ambilUlasan.execute(placeId: currentPlace.id, initialRating: currentPlace.initialRating);
    }, trackStatus: false);
    if (summary != null) {
      _reviews = summary.reviews;
      _averageRating = summary.averageRating;
    }
    notifyListeners();
    return summary != null;
  }
}
