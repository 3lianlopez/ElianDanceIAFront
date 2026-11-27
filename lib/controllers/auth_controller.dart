import 'package:flutter/foundation.dart';

import '../services/google_auth_service.dart';

class AuthController extends ChangeNotifier {
  AuthController({required this.service});

  final GoogleAuthService service;

  GoogleSession? session;
  bool isInitializing = true;
  bool isBusy = false;
  String? status;
  String? error;
  bool _isDisposed = false;

  @override
  void dispose() {
    _isDisposed = true;
    super.dispose();
  }

  Future<void> initialize() async {
    try {
      session = await service.restoreSession();
    } catch (exception) {
      error = 'No se pudo recuperar la sesión: $exception';
    } finally {
      isInitializing = false;
      _notifyIfActive();
    }
  }

  Future<void> signIn() async {
    _startRequest('Abriendo el inicio de sesión de Google...');
    try {
      session = await service.signIn();
      status = null;
      error = null;
    } catch (exception) {
      status = null;
      error = 'No se pudo iniciar sesión: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  Future<void> signInWithLocalAccessCode(String accessCode) async {
    _startRequest('Conectando al servidor local...');
    try {
      session = await service.signInWithLocalAccessCode(accessCode);
      status = null;
      error = null;
    } catch (exception) {
      status = null;
      error = 'No se pudo acceder al servidor local: $exception';
    } finally {
      isBusy = false;
      _notifyIfActive();
    }
  }

  Future<void> signOut() async {
    final currentSession = session;
    if (currentSession == null || isBusy) return;

    _startRequest('Cerrando sesión...');
    try {
      await service.signOut(currentSession.accessToken);
      status = null;
      error = null;
    } catch (exception) {
      status = null;
      error =
          'Se cerró la sesión local, pero no se pudo notificar '
          'al servidor: $exception';
    } finally {
      session = null;
      isBusy = false;
      _notifyIfActive();
    }
  }

  void clearError() {
    if (error == null) return;
    error = null;
    notifyListeners();
  }

  void _startRequest(String status) {
    isBusy = true;
    this.status = status;
    error = null;
    _notifyIfActive();
  }

  void _notifyIfActive() {
    if (!_isDisposed) notifyListeners();
  }
}
