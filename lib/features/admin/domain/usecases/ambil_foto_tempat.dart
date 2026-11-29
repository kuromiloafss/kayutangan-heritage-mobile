import '../../../../core/services/camera_service.dart';

export '../../../../core/services/camera_service.dart'
    show CameraFailure, CameraResult, CapturedPhoto;

/// Mengambil foto dokumentasi tempat dari kamera (khusus admin).
class AmbilFotoTempat {
  final CameraService cameraService;

  const AmbilFotoTempat({required this.cameraService});

  Future<CameraResult> execute({required bool isAdmin}) async {
    if (!isAdmin) {
      throw StateError('Fitur ini hanya untuk admin.');
    }
    return cameraService.capturePhoto();
  }

  Future<bool> bukaPengaturanKamera() => cameraService.openAppSettings();
}
