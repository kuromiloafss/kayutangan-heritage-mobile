import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart' show Geolocator;

import '../utils/app_logger.dart';
import '../utils/file_validator.dart';

/// Penyebab kegagalan pengambilan foto.
enum CameraFailure {
  permissionDenied,
  permissionPermanentlyDenied,
  unavailable,
  cancelled,
  emptyFile,
  unsupportedFormat,
  tooLarge,
}

class CapturedPhoto {
  final String path;
  final int sizeBytes;
  final DateTime capturedAt;

  const CapturedPhoto({
    required this.path,
    required this.sizeBytes,
    required this.capturedAt,
  });
}

/// Hasil pengambilan foto: berisi [photo] ATAU [failure].
class CameraResult {
  final CapturedPhoto? photo;
  final CameraFailure? failure;

  const CameraResult.success(CapturedPhoto this.photo) : failure = null;

  const CameraResult.failure(CameraFailure this.failure) : photo = null;

  bool get isSuccess => photo != null;
}

/// Service kamera perangkat. Dipakai HANYA oleh fitur admin (lihat
/// guard route admin); halaman pengunjung tidak memanggil service ini.
abstract class CameraService {
  Future<CameraResult> capturePhoto();

  Future<bool> openAppSettings();
}

class DeviceCameraService implements CameraService {
  final ImagePicker _picker;

  DeviceCameraService({ImagePicker? picker})
    : _picker = picker ?? ImagePicker();

  /// Izin kamera diminta oleh image_picker saat kamera dibuka (Android:
  /// karena CAMERA dideklarasikan di manifest; iOS: NSCameraUsageDescription).
  /// Bila ditolak, plugin melempar `camera_access_denied`.
  @override
  Future<CameraResult> capturePhoto() async {
    try {
      final file = await _picker.pickImage(
        source: ImageSource.camera,
        // Kompresi & resize di sisi perangkat agar ukuran upload kecil.
        maxWidth: 1920,
        maxHeight: 1920,
        imageQuality: 85,
        preferredCameraDevice: CameraDevice.rear,
      );
      if (file == null) {
        return const CameraResult.failure(CameraFailure.cancelled);
      }

      final size = await file.length();
      final validation = FileValidator.validateImage(
        path: file.path,
        sizeBytes: size,
      );
      if (validation != null) {
        return CameraResult.failure(switch (validation) {
          FileValidationError.emptyFile => CameraFailure.emptyFile,
          FileValidationError.unsupportedFormat =>
            CameraFailure.unsupportedFormat,
          FileValidationError.tooLarge => CameraFailure.tooLarge,
        });
      }

      return CameraResult.success(
        CapturedPhoto(
          path: file.path,
          sizeBytes: size,
          capturedAt: DateTime.now(),
        ),
      );
    } on PlatformException catch (error) {
      AppLogger.error('Camera capture failed', error);
      if (error.code == 'camera_access_denied') {
        return const CameraResult.failure(CameraFailure.permissionDenied);
      }
      return const CameraResult.failure(CameraFailure.unavailable);
    }
  }

  @override
  Future<bool> openAppSettings() => Geolocator.openAppSettings();
}
