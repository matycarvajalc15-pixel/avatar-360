import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../services/api_service.dart';

class AuthProvider extends ChangeNotifier {
  UserProfile? _user;
  String?      _token;
  bool         _initialized = false;

  UserProfile? get user          => _user;
  String?      get token         => _token;
  bool         get isAuthenticated => _token != null && _user != null;
  bool         get initialized   => _initialized;

  final _api = ApiService();

  AuthProvider() {
    _loadFromStorage();
  }

  // ── Cargar sesión guardada ─────────────────────────────────────
  Future<void> _loadFromStorage() async {
    final prefs = await SharedPreferences.getInstance();
    final tokenStr = prefs.getString('auth_token');
    final userStr  = prefs.getString('auth_user');

    if (tokenStr != null && userStr != null) {
      _token = tokenStr;
      _user  = UserProfile.fromJson(
          jsonDecode(userStr) as Map<String, dynamic>);
    }
    _initialized = true;
    notifyListeners();
  }

  // ── Guardar sesión ─────────────────────────────────────────────
  Future<void> _saveToStorage() async {
    final prefs = await SharedPreferences.getInstance();
    if (_token != null && _user != null) {
      await prefs.setString('auth_token', _token!);
      await prefs.setString('auth_user', jsonEncode(_user!.toJson()));
    }
  }

  // ── Registro ───────────────────────────────────────────────────
  /// Retorna null si tuvo éxito, o un mensaje de error.
  Future<String?> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final result = await _api.register(
        name: name, email: email, password: password,
      );
      _token = result.token;
      _user  = result.user;
      await _saveToStorage();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error inesperado. Inténtalo de nuevo.';
    }
  }

  // ── Login ──────────────────────────────────────────────────────
  /// Retorna null si tuvo éxito, o un mensaje de error.
  Future<String?> login(String email, String password) async {
    try {
      final result = await _api.login(email: email, password: password);
      _token = result.token;
      _user  = result.user;
      await _saveToStorage();
      notifyListeners();
      return null;
    } on ApiException catch (e) {
      return e.message;
    } catch (_) {
      return 'Error de conexión. Verifica tu internet.';
    }
  }

  // ── Logout ─────────────────────────────────────────────────────
  Future<void> logout() async {
    _token = null;
    _user  = null;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('auth_token');
    await prefs.remove('auth_user');
    notifyListeners();
  }
}
