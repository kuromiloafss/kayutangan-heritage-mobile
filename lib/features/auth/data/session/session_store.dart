import 'package:flutter/foundation.dart';

import '../../domain/entities/user.dart';
import '../../domain/repositories/session_repository.dart';

/// Sumber kebenaran pengguna yang sedang login di memori (implementasi
/// [SessionRepository]). Fitur lain membacanya lewat use case domain;
/// router & DI memakainya langsung sebagai infrastruktur.
class SessionStore extends ChangeNotifier implements SessionRepository {
  User? _currentUser;

  @override
  User? get currentUser => _currentUser;
  bool get isLoggedIn => _currentUser != null;
  bool get isAdmin => _currentUser?.isAdmin ?? false;

  void setUser(User user) {
    _currentUser = user;
    notifyListeners();
  }

  void clear() {
    if (_currentUser == null) return;
    _currentUser = null;
    notifyListeners();
  }
}
