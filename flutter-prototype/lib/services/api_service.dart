import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

/// Servicio de conexión con el servidor de procesamiento 3D.
///
/// Base URL: configura según el entorno (dev / producción).
/// Todos los endpoints asumen que el servidor expone:
///   POST /api/auth/register
///   POST /api/auth/login
///   POST /api/avatar/upload      → retorna { jobId }
///   GET  /api/avatar/job/:id     → retorna { status, modelUrl?, error? }
///   GET  /api/avatar/models      → retorna [{ id, name, modelUrl, date }]
class ApiService {
  // ── Configuración ──────────────────────────────────────────────
  static const String _baseUrl =
      'https://176c8070-882c-40fc-a7a1-36a62b79372f-00-3exfupa0dhrea.riker.replit.dev'; // Servidor Replit dev

  // Dio con interceptores de logging y retry
  late final Dio _dio;

  ApiService() {
    _dio = Dio(
      BaseOptions(
        baseUrl: _baseUrl,
        connectTimeout: const Duration(seconds: 15),
        receiveTimeout: const Duration(seconds: 60),
        headers: {'Accept': 'application/json'},
      ),
    );

    // Interceptor de logging
    _dio.interceptors.add(LogInterceptor(
      requestBody:  true,
      responseBody: true,
      logPrint: (o) => debugPrint('[API] $o'),
    ));

    // Interceptor de errores globales
    _dio.interceptors.add(InterceptorsWrapper(
      onError: (DioException e, handler) {
        debugPrint('[API Error] ${e.message}');
        handler.next(e);
      },
    ));
  }

  // ────────────────────────────────────────────────────────────────
  // AUTH — Registro
  // ────────────────────────────────────────────────────────────────

  /// Registra un nuevo usuario.
  /// Retorna el token JWT en caso de éxito, o lanza [ApiException].
  Future<AuthResult> register({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/api/auth/register',
        data: {'name': name, 'email': email, 'password': password},
      );
      return AuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ────────────────────────────────────────────────────────────────
  // AUTH — Login
  // ────────────────────────────────────────────────────────────────

  /// Autentica al usuario.
  /// Retorna el token JWT y el perfil básico.
  Future<AuthResult> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/api/auth/login',
        data: {'email': email, 'password': password},
      );
      return AuthResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ────────────────────────────────────────────────────────────────
  // AVATAR — Subir video
  // ────────────────────────────────────────────────────────────────

  /// Sube el archivo de video al servidor para iniciar el procesamiento 3D.
  ///
  /// [videoPath]  — ruta local del archivo .mp4
  /// [token]      — JWT del usuario autenticado
  /// [onProgress] — callback con bytes enviados y total
  ///
  /// Retorna el [jobId] del proceso de generación 3D.
  Future<String> uploadVideo({
    required String videoPath,
    required String token,
    void Function(int sent, int total)? onProgress,
  }) async {
    try {
      final formData = FormData.fromMap({
        'video': await MultipartFile.fromFile(
          videoPath,
          filename: 'avatar_360.mp4',
        ),
        'type': '360_video',
        'duration': '30',
      });

      final response = await _dio.post(
        '/api/avatar/upload',
        data: formData,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        onSendProgress: (sent, total) => onProgress?.call(sent, total),
      );

      final data = response.data as Map<String, dynamic>;
      return data['jobId'] as String;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ────────────────────────────────────────────────────────────────
  // AVATAR — Estado del job
  // ────────────────────────────────────────────────────────────────

  /// Consulta el estado actual de un job de procesamiento 3D.
  ///
  /// Respuesta del servidor:
  /// ```json
  /// {
  ///   "status": "queued" | "processing" | "completed" | "failed",
  ///   "progress": 0.0 - 1.0,
  ///   "modelUrl": "https://cdn.../model.glb",  // solo si completed
  ///   "error": "descripción del error"          // solo si failed
  /// }
  /// ```
  Future<Map<String, dynamic>> checkJobStatus(String jobId) async {
    try {
      final response = await _dio.get('/api/avatar/job/$jobId');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ────────────────────────────────────────────────────────────────
  // AVATAR — Listar modelos del usuario
  // ────────────────────────────────────────────────────────────────

  /// Retorna la lista de modelos 3D generados por el usuario.
  Future<List<AvatarModel>> getUserModels(String token) async {
    try {
      final response = await _dio.get(
        '/api/avatar/models',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      final list = response.data as List<dynamic>;
      return list
          .map((e) => AvatarModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } on DioException catch (e) {
      throw _handleDioError(e);
    }
  }

  // ────────────────────────────────────────────────────────────────
  // Helper de errores
  // ────────────────────────────────────────────────────────────────

  ApiException _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return ApiException('Tiempo de conexión agotado. Verifica tu internet.');
    }
    if (e.type == DioExceptionType.connectionError) {
      return ApiException(
          'Sin conexión a internet. Revisa tu red e inténtalo de nuevo.');
    }
    if (e.response != null) {
      final status = e.response!.statusCode ?? 0;
      final body   = e.response!.data;
      final msg    = _extractMessage(body);
      if (status == 401) return ApiException('Credenciales inválidas.');
      if (status == 409) return ApiException('El correo ya está registrado.');
      if (status == 413) return ApiException('El video es demasiado grande.');
      if (status >= 500) return ApiException('Error del servidor ($status). Inténtalo más tarde.');
      return ApiException(msg ?? 'Error $status');
    }
    return ApiException(e.message ?? 'Error desconocido');
  }

  String? _extractMessage(dynamic body) {
    if (body is Map) return body['message'] as String?;
    if (body is String) return body;
    return null;
  }
}

// ── Tipos de datos ─────────────────────────────────────────────────────────

class AuthResult {
  final String token;
  final UserProfile user;

  AuthResult({required this.token, required this.user});

  factory AuthResult.fromJson(Map<String, dynamic> json) => AuthResult(
        token: json['token'] as String,
        user:  UserProfile.fromJson(json['user'] as Map<String, dynamic>),
      );
}

class UserProfile {
  final String id;
  final String name;
  final String email;

  UserProfile({required this.id, required this.name, required this.email});

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id:    json['id']    as String,
        name:  json['name']  as String,
        email: json['email'] as String,
      );

  Map<String, dynamic> toJson() => {'id': id, 'name': name, 'email': email};
}

class AvatarModel {
  final String id;
  final String name;
  final String modelUrl;
  final String date;

  AvatarModel(
      {required this.id,
      required this.name,
      required this.modelUrl,
      required this.date});

  factory AvatarModel.fromJson(Map<String, dynamic> json) => AvatarModel(
        id:       json['id']       as String,
        name:     json['name']     as String,
        modelUrl: json['modelUrl'] as String,
        date:     json['date']     as String,
      );
}

class ApiException implements Exception {
  final String message;
  ApiException(this.message);
  @override
  String toString() => message;
}

// ── Función de debugging (solo importar flutter/material.dart para debugPrint)
void debugPrint(String msg) {
  // ignore: avoid_print
  print(msg);
}
