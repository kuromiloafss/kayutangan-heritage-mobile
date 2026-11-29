import '../../../../core/presentation/base_view_model.dart';
import '../../domain/entities/user.dart';
import '../../domain/usecases/login_user.dart';
import '../../domain/usecases/logout_user.dart';
import '../../domain/usecases/pulihkan_sesi.dart';
import '../../domain/usecases/register_user.dart';

/// State autentikasi: login, registrasi, restore sesi, dan logout.
/// Hanya menyimpan state dan memanggil use case.
class AuthViewModel extends BaseViewModel {
  final LoginUser _loginUser;
  final RegisterUser _registerUser;
  final PulihkanSesi _pulihkanSesi;
  final LogoutUser _logoutUser;

  User? _user;
  bool _isSubmitting = false;
  bool _sessionChecked = false;

  AuthViewModel({
    required this._loginUser,
    required this._registerUser,
    required this._pulihkanSesi,
    required this._logoutUser,
  });

  User? get user => _user;
  bool get isLoggedIn => _user != null;
  bool get isAdmin => _user?.isAdmin ?? false;
  bool get isSubmitting => _isSubmitting;

  /// `true` setelah pengecekan sesi tersimpan selesai (untuk splash).
  bool get sessionChecked => _sessionChecked;

  Future<void> restoreSession() async {
    final session = await runGuarded(_pulihkanSesi.execute);
    _user = session?.user;
    _sessionChecked = true;
    notifyListeners();
  }

  Future<bool> login({
    required String identifier,
    required String password,
    required String languageCode,
  }) async {
    if (_isSubmitting) return false; // cegah double submit
    _isSubmitting = true;
    final session = await runGuarded(
      () => _loginUser.execute(
        identifier: identifier,
        password: password,
        languageCode: languageCode,
      ),
      trackStatus: false,
    );
    _isSubmitting = false;
    _user = session?.user;
    notifyListeners();
    return session != null;
  }

  /// Mendaftar lalu langsung login agar pengguna masuk ke beranda.
  Future<bool> register({
    required String name,
    required String email,
    required String phone,
    required String password,
    required String confirmPassword,
    required String languageCode,
  }) async {
    if (_isSubmitting) return false;
    _isSubmitting = true;
    final session = await runGuarded(() async {
      await _registerUser.execute(
        name: name,
        email: email,
        phone: phone,
        password: password,
        confirmPassword: confirmPassword,
        languageCode: languageCode,
      );
      return _loginUser.execute(
        identifier: email,
        password: password,
        languageCode: languageCode,
      );
    }, trackStatus: false);
    _isSubmitting = false;
    _user = session?.user;
    notifyListeners();
    return session != null;
  }

  /// [deviceToken] = ID registrasi FCM perangkat ini (bila ada) agar
  /// dilepas dari notifikasi akun ini.
  Future<void> logout({String? deviceToken}) async {
    await runGuarded(
      () => _logoutUser.execute(deviceToken: deviceToken),
      trackStatus: false,
    );
    _user = null;
    notifyListeners();
  }
}
