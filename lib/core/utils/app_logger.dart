import 'package:flutter/foundation.dart';

/// Logger sederhana yang HANYA aktif di debug build.
///
/// Jangan pernah mengirim token, password, atau body request/response
/// ke logger ini.
class AppLogger {
  const AppLogger._();

  static void debug(String message) {
    if (kDebugMode) debugPrint('[DEBUG] $message');
  }

  static void info(String message) {
    if (kDebugMode) debugPrint('[INFO] $message');
  }

  static void warning(String message) {
    if (kDebugMode) debugPrint('[WARN] $message');
  }

  static void error(String message, [Object? error]) {
    if (!kDebugMode) return;
    // Hanya tipe error yang dicetak agar detail sensitif tidak bocor.
    final type = error == null ? '' : ' (${error.runtimeType})';
    debugPrint('[ERROR] $message$type');
  }
}
