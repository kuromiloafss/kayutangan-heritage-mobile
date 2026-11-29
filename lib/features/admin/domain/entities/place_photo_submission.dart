/// Foto dokumentasi tempat wisata yang diambil admin.
class PlacePhotoSubmission {
  final String placeId;
  final String placeName;
  final String localPath;
  final int sizeBytes;
  final DateTime capturedAt;
  final double? latitude;
  final double? longitude;
  final String note;

  const PlacePhotoSubmission({
    required this.placeId,
    required this.placeName,
    required this.localPath,
    required this.sizeBytes,
    required this.capturedAt,
    this.latitude,
    this.longitude,
    this.note = '',
  });

  bool get hasLocation => latitude != null && longitude != null;
}
