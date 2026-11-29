import '../entities/place_photo_submission.dart';

abstract class PlacePhotoRepository {
  Future<void> submit(PlacePhotoSubmission submission);

  Future<List<PlacePhotoSubmission>> getSubmissions();
}
