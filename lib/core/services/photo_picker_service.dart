import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../utils/app_logger.dart';

/// Gambar yang dipilih pengguna (bytes; bekerja di Android, iOS, dan Web).
class PickedImage {
  final String name;
  final Uint8List bytes;

  const PickedImage({required this.name, required this.bytes});
}

enum PhotoPickFailure { permissionDenied, unavailable }

class PhotoPickResult {
  final List<PickedImage> images;
  final PhotoPickFailure? failure;

  const PhotoPickResult(this.images) : failure = null;
  const PhotoPickResult.failure(PhotoPickFailure this.failure) : images = const [];
}

/// Pemilih foto untuk lampiran ulasan pengunjung.
abstract class PhotoPickerService {
  /// Pilih beberapa foto sekaligus dari galeri.
  Future<PhotoPickResult> pickFromGallery({int limit = 5});

  /// Ambil satu foto dari kamera.
  Future<PhotoPickResult> pickFromCamera();
}

class DevicePhotoPickerService implements PhotoPickerService {
  final ImagePicker _picker;

  DevicePhotoPickerService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  Future<PhotoPickResult> _guard(Future<List<XFile>> Function() pick) async {
    try {
      final files = await pick();
      return PhotoPickResult([
        for (final file in files) PickedImage(name: file.name, bytes: await file.readAsBytes()),
      ]);
    } on PlatformException catch (error) {
      AppLogger.error('Photo picker failed', error);
      return PhotoPickResult.failure(
        error.code.contains('access_denied') ? PhotoPickFailure.permissionDenied : PhotoPickFailure.unavailable,
      );
    }
  }

  // Resize & kompresi di perangkat agar ukuran unggahan kecil.
  @override
  Future<PhotoPickResult> pickFromGallery({int limit = 5}) => _guard(
    () => _picker.pickMultiImage(maxWidth: 1920, maxHeight: 1920, imageQuality: 85, limit: limit > 1 ? limit : null),
  );

  @override
  Future<PhotoPickResult> pickFromCamera() => _guard(() async {
    final file = await _picker.pickImage(source: ImageSource.camera, maxWidth: 1920, maxHeight: 1920, imageQuality: 85);
    return file == null ? const <XFile>[] : [file];
  });
}
