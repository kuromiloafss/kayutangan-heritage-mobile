import 'package:http/http.dart' as http;

import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/api_response.dart';
import '../../domain/entities/place_photo_submission.dart';
import '../../domain/repositories/place_photo_repository.dart';

/// Upload foto tempat ke `POST /admin/tempat/:id/foto` (multipart, field
/// `foto`, khusus admin). Server memvalidasi isi file (JPG/PNG/WEBP) & ukuran.
class PlacePhotoRepositoryApi implements PlacePhotoRepository {
  final ApiClient _client;

  /// Membuat part multipart dari path lokal (dapat diganti di test).
  final Future<http.MultipartFile> Function(String field, String path) _fileFromPath;

  /// Riwayat unggahan yang berhasil selama aplikasi berjalan.
  final List<PlacePhotoSubmission> _uploaded = [];

  PlacePhotoRepositoryApi(
    this._client, {
    Future<http.MultipartFile> Function(String field, String path)? fileFromPath,
  }) : _fileFromPath = fileFromPath ?? http.MultipartFile.fromPath;

  @override
  Future<void> submit(PlacePhotoSubmission submission) async {
    final file = await _fileFromPath('foto', submission.localPath);
    ApiResponse.ensureSuccess(
      await _client.postMultipart(
        ApiEndpoints.adminPlacePhoto(submission.placeId),
        files: [file],
      ),
    );
    _uploaded.insert(0, submission);
  }

  @override
  Future<List<PlacePhotoSubmission>> getSubmissions() async =>
      List.unmodifiable(_uploaded);
}
