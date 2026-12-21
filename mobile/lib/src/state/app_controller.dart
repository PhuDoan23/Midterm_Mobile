import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import '../core/errors.dart';
import '../core/storage.dart';
import '../models/user.dart';
import '../repositories/exam_repository.dart';

class AppController extends ChangeNotifier {
  AppController({
    required this.config,
    required this.repository,
    required this.draftStorage,
  });

  final AppConfig config;
  final ExamRepository repository;
  final KeyValueStorage draftStorage;

  UserProfile? _user;
  bool _initializing = true;
  bool _busy = false;
  String? _errorMessage;

  UserProfile? get user => _user;
  bool get initializing => _initializing;
  bool get busy => _busy;
  String? get errorMessage => _errorMessage;
  bool get isLoggedIn => _user != null;
  bool get isLecturer => _user?.isSuperuser ?? false;

  Future<void> initialize() async {
    _initializing = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await repository.restoreSession();
    } catch (e) {
      _user = null;
      _errorMessage = e.toString();
    } finally {
      _initializing = false;
      notifyListeners();
    }
  }

  Future<bool> login({required String email, required String password}) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await repository.login(email: email, password: password);
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Đăng nhập thất bại: $e';
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<bool> loginDemoRole({required bool asLecturer}) async {
    _busy = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await repository.loginDemoRole(asLecturer: asLecturer);
      return true;
    } on AppException catch (e) {
      _errorMessage = e.message;
      return false;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    final prevUserId = _user?.id;
    await repository.logout();
    // Remember active draft pointer is always scoped by userId so logout
    // never exposes one user's session to another user.
    if (prevUserId != null) {
      await draftStorage.delete('active_attempt_$prevUserId');
    }
    _user = null;
    _errorMessage = null;
    notifyListeners();
  }

  void clearError() {
    _errorMessage = null;
    notifyListeners();
  }
}
