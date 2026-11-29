import 'package:flutter/foundation.dart';

import '../error/error_mapper.dart';

enum ViewStatus { idle, loading, success, error }

/// Basis semua ViewModel: menyatukan pola loading / error / success sehingga
/// setiap ViewModel tidak lagi menulis ulang try-catch yang sama.
abstract class BaseViewModel extends ChangeNotifier {
  ViewStatus _status = ViewStatus.idle;
  String? _errorMessage;
  bool _disposed = false;

  ViewStatus get status => _status;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ViewStatus.loading;
  bool get hasError => _status == ViewStatus.error;
  bool get isDisposed => _disposed;

  /// Menjalankan [action] dengan status loading & pemetaan error otomatis.
  ///
  /// - Mengembalikan hasil [action] bila sukses, `null` bila gagal.
  /// - [trackStatus] = false untuk aksi sekunder (misal submit form di
  ///   halaman yang sudah tampil) agar konten halaman tidak berganti menjadi
  ///   tampilan loading/error penuh. Gunakan flag submit milik ViewModel.
  @protected
  Future<T?> runGuarded<T>(
    Future<T> Function() action, {
    bool trackStatus = true,
  }) async {
    _errorMessage = null;
    if (trackStatus) _status = ViewStatus.loading;
    notifyListeners();
    try {
      final result = await action();
      if (trackStatus) _status = ViewStatus.success;
      return result;
    } catch (error) {
      _errorMessage = ErrorMapper.toMessage(error);
      if (trackStatus) _status = ViewStatus.error;
      return null;
    } finally {
      notifyListeners();
    }
  }

  @protected
  void setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }

  @protected
  void resetStatus() {
    _status = ViewStatus.idle;
    _errorMessage = null;
  }

  @override
  void notifyListeners() {
    // Mencegah error "used after being disposed" saat future selesai
    // setelah halaman ditutup.
    if (!_disposed) super.notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
