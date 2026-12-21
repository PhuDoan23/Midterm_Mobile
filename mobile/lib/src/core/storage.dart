import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

abstract interface class KeyValueStorage {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class SharedPrefsStorage implements KeyValueStorage {
  SharedPrefsStorage([SharedPreferences? instance]) : _instance = instance;

  SharedPreferences? _instance;

  Future<SharedPreferences> _prefs() async =>
      _instance ??= await SharedPreferences.getInstance();

  @override
  Future<String?> read(String key) async => (await _prefs()).getString(key);

  @override
  Future<void> write(String key, String value) async {
    await (await _prefs()).setString(key, value);
  }

  @override
  Future<void> delete(String key) async {
    await (await _prefs()).remove(key);
  }
}

class SecureTokenStorage implements KeyValueStorage {
  const SecureTokenStorage([
    FlutterSecureStorage storage = const FlutterSecureStorage(),
  ]) : _storage = storage;

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

class InMemoryStorage implements KeyValueStorage {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}
