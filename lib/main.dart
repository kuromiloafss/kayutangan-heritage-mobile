import 'package:flutter/material.dart';

import 'app.dart';
import 'core/config/app_config.dart';
import 'core/di/app_dependencies.dart';
import 'core/localization/app_language.dart';

/// Jalankan dengan konfigurasi environment, contoh:
/// `flutter run --dart-define-from-file=env/dev.json`
/// (lihat `env/dev.example.json` & README).
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final dependencies = AppDependencies.create(
    config: AppConfig.fromEnvironment(),
  );
  await AppLanguage.load(dependencies.preferences);
  // Aman dipanggil walau Firebase belum dikonfigurasi: service akan
  // berstatus `notConfigured` tanpa menghentikan aplikasi.
  await dependencies.notificationService.initialize();

  runApp(KayutanganApp(dependencies: dependencies));
}
