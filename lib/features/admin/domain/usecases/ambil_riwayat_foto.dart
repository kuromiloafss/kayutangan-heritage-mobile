import '../entities/place_photo_submission.dart';
import '../repositories/place_photo_repository.dart';

/// Daftar foto yang sudah dikirim admin pada sesi ini.
class AmbilRiwayatFoto {
  final PlacePhotoRepository repository;

  const AmbilRiwayatFoto({required this.repository});

  Future<List<PlacePhotoSubmission>> execute() => repository.getSubmissions();
}
