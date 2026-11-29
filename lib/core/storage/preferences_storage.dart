import 'package:shared_preferences/shared_preferences.dart';

/// Penyimpanan preferensi NON-sensitif (misal bahasa).
/// Data sensitif wajib memakai `SecureStorage`.
abstract class PreferencesStorage {
  Future<String?> getString(String key);

  Future<void> setString(String key, String value);
}

class SharedPreferencesStorage implements PreferencesStorage {
  final SharedPreferencesAsync _prefs;

  SharedPreferencesStorage({SharedPreferencesAsync? prefs})
    : _prefs = prefs ?? SharedPreferencesAsync();

  @override
  Future<String?> getString(String key) => _prefs.getString(key);

  @override
  Future<void> setString(String key, String value) =>
      _prefs.setString(key, value);
}

class InMemoryPreferencesStorage implements PreferencesStorage {
  final Map<String, String> _values = {};

  @override
  Future<String?> getString(String key) async => _values[key];

  @override
  Future<void> setString(String key, String value) async =>
      _values[key] = value;
}
