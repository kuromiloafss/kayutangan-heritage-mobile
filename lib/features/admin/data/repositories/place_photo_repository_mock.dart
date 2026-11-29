import '../../domain/entities/place_photo_submission.dart';
import '../../domain/repositories/place_photo_repository.dart';

/// Antrian unggahan foto sementara (in-memory).
///
/// Backend belum memiliki endpoint upload foto tempat (multipart). Saat
/// endpoint tersedia, buat `PlacePhotoRepositoryApi` yang mengirim file via
/// `http.MultipartRequest` lalu daftarkan di `AppDependencies`.
class PlacePhotoRepositoryMock implements PlacePhotoRepository {
  final List<PlacePhotoSubmission> _queue = [];

  @override
  Future<void> submit(PlacePhotoSubmission submission) async {
    _queue.insert(0, submission);
  }

  @override
  Future<List<PlacePhotoSubmission>> getSubmissions() async =>
      List.unmodifiable(_queue);
}
