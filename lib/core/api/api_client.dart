import 'package:dio/dio.dart';
import '../config/environment.dart';
import '../storage/token_storage.dart';
import '../utils/app_logger.dart';
import 'interceptors/auth_interceptor.dart';
import 'interceptors/logging_interceptor.dart';

/// Cliente HTTP centralizado usando Dio
/// 
/// Características:
/// - BaseURL configurable por entorno
/// - Interceptores para autenticación automática (JWT)
/// - Interceptores para logging de peticiones/respuestas
/// - Manejo automático de renovación de token (401)
/// - Timeouts configurables
class ApiClient {
  late final Dio _dio;
  final TokenStorage _tokenStorage;
  
  ApiClient(this._tokenStorage) {
    _dio = Dio(
      BaseOptions(
        baseUrl: Environment.baseUrl,
        connectTimeout: Duration(milliseconds: Environment.connectTimeout),
        receiveTimeout: Duration(milliseconds: Environment.receiveTimeout),
        headers: {
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    
    _setupInterceptors();
    
    AppLogger.info('ApiClient inicializado', category: AppLogger.categoryNetwork);
    AppLogger.info('BaseURL: ${Environment.baseUrl}', category: AppLogger.categoryNetwork);
    AppLogger.info('Entorno: ${Environment.environmentName}', category: AppLogger.categoryNetwork);
  }
  
  /// Configurar interceptores en el orden correcto
  void _setupInterceptors() {
    _dio.interceptors.clear();
    
    // 1. Logging Interceptor (primero para ver todo)
    _dio.interceptors.add(LoggingInterceptor());
    
    // 2. Auth Interceptor (añade token y maneja renovación)
    _dio.interceptors.add(AuthInterceptor(_tokenStorage, _dio));
    
    AppLogger.debug('Interceptores configurados: LoggingInterceptor, AuthInterceptor', 
      category: AppLogger.categoryNetwork);
  }
  
  // =================== MÉTODOS HTTP ===================
  
  /// GET request
  Future<Response> get(
    String path, {
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.get(
        path,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  
  /// POST request
  Future<Response> post(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.post(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  
  /// PUT request
  Future<Response> put(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.put(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  
  /// PATCH request
  Future<Response> patch(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.patch(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  
  /// DELETE request
  Future<Response> delete(
    String path, {
    dynamic data,
    Map<String, dynamic>? queryParameters,
    Options? options,
  }) async {
    try {
      return await _dio.delete(
        path,
        data: data,
        queryParameters: queryParameters,
        options: options,
      );
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }
  
  // =================== ERROR HANDLING ===================
  
  /// Convertir DioException en excepciones específicas del dominio
  Exception _handleError(DioException error) {
    AppLogger.error('DioException capturado', error: error, category: AppLogger.categoryNetwork);
    
    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
        return TimeoutException('La petición tardó demasiado tiempo');
        
      case DioExceptionType.badResponse:
        return _handleResponseError(error.response);
        
      case DioExceptionType.cancel:
        return CancelledException('La petición fue cancelada');
        
      case DioExceptionType.connectionError:
        return ConnectionException('Error de conexión. Verifica tu internet.');
        
      case DioExceptionType.badCertificate:
        return SecurityException('Certificado SSL inválido');
        
      case DioExceptionType.unknown:
        return UnknownApiException('Error desconocido: ${error.message}');
    }
  }
  
  /// Manejar errores HTTP específicos (4xx, 5xx)
  Exception _handleResponseError(Response? response) {
    if (response == null) {
      return UnknownApiException('Respuesta nula del servidor');
    }
    
    final statusCode = response.statusCode ?? 0;
    final errorData = response.data;
    
    // Intentar extraer mensaje de error del servidor
    String errorMessage = 'Error HTTP $statusCode';
    String? errorCode;
    
    if (errorData is Map<String, dynamic>) {
      errorMessage = errorData['error']?['message'] ?? errorMessage;
      errorCode = errorData['error']?['code'];
    }
    
    AppLogger.error('Error HTTP $statusCode: $errorMessage (code: $errorCode)', 
      category: AppLogger.categoryNetwork);
    
    switch (statusCode) {
      case 400:
        return BadRequestException(errorMessage, errorCode: errorCode);
      case 401:
        return UnauthorizedException(errorMessage);
      case 404:
        return NotFoundException(errorMessage, errorCode: errorCode);
      case 409:
        return ConflictException(errorMessage, errorCode: errorCode);
      case 500:
      case 502:
      case 503:
        return ServerException(errorMessage);
    }
    
    return UnknownApiException(errorMessage);
  }
  
  /// Acceso directo a la instancia de Dio (para casos especiales)
  Dio get dio => _dio;
}

// =================== CUSTOM EXCEPTIONS ===================

/// Excepción base para errores de API
abstract class ApiException implements Exception {
  final String message;
  final String? errorCode;
  
  ApiException(this.message, {this.errorCode});
  
  @override
  String toString() => message;
}

/// 400 Bad Request - Datos inválidos
class BadRequestException extends ApiException {
  BadRequestException(super.message, {super.errorCode});
}

/// 401 Unauthorized - Token inválido o expirado
class UnauthorizedException extends ApiException {
  UnauthorizedException(super.message) : super(errorCode: 'UNAUTHORIZED');
}

/// 404 Not Found - Recurso no encontrado
class NotFoundException extends ApiException {
  NotFoundException(super.message, {super.errorCode});
}

/// 409 Conflict - Conflicto (ej. UUID duplicado)
class ConflictException extends ApiException {
  ConflictException(super.message, {super.errorCode});
}

/// 500 Internal Server Error - Error del servidor
class ServerException extends ApiException {
  ServerException(super.message) : super(errorCode: 'INTERNAL_SERVER_ERROR');
}

/// Timeout - Petición tardó demasiado
class TimeoutException extends ApiException {
  TimeoutException(super.message) : super(errorCode: 'TIMEOUT');
}

/// Petición cancelada
class CancelledException extends ApiException {
  CancelledException(super.message) : super(errorCode: 'CANCELLED');
}

/// Error de conexión
class ConnectionException extends ApiException {
  ConnectionException(super.message) : super(errorCode: 'CONNECTION_ERROR');
}

/// Error de seguridad (SSL)
class SecurityException extends ApiException {
  SecurityException(super.message) : super(errorCode: 'SECURITY_ERROR');
}

/// Error desconocido
class UnknownApiException extends ApiException {
  UnknownApiException(super.message) : super(errorCode: 'UNKNOWN_ERROR');
}
