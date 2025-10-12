import '../utils/app_logger.dart';
import 'secure_storage_interface.dart';

/// Servicio para gestionar el almacenamiento seguro de tokens y datos de autenticación
/// 
/// Usa SecureStorageInterface que se adapta a la plataforma:
/// - Móvil: FlutterSecureStorage (Keychain/Keystore)
/// - Web: localStorage del navegador
/// 
/// Almacena de forma segura:
/// - Access Token (JWT)
/// - Refresh Token
/// - User ID
class TokenStorage {
  final SecureStorageInterface _secureStorage;
  
  // Keys para el almacenamiento
  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';
  static const String _userRoleKey = 'user_role';
  
  /// Constructor que acepta cualquier implementación de SecureStorageInterface
  /// permitiendo adaptarse a diferentes plataformas
  TokenStorage(this._secureStorage);
  
  // =================== ACCESS TOKEN ===================
  
  /// Guardar access token
  Future<void> saveAccessToken(String token) async {
    try {
      await _secureStorage.write(key: _accessTokenKey, value: token);
      AppLogger.info('Access token guardado correctamente', category: AppLogger.categoryAuth);
    } catch (e) {
      AppLogger.error('Error al guardar access token', error: e, category: AppLogger.categoryAuth);
      rethrow;
    }
  }
  
  /// Obtener access token
  Future<String?> getAccessToken() async {
    try {
      final token = await _secureStorage.read(key: _accessTokenKey);
      if (token != null) {
        AppLogger.info('Access token recuperado', category: AppLogger.categoryAuth);
      }
      return token;
    } catch (e) {
      AppLogger.error('Error al leer access token', error: e, category: AppLogger.categoryAuth);
      return null;
    }
  }
  
  /// Verificar si existe access token
  Future<bool> hasAccessToken() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
  
  // =================== REFRESH TOKEN ===================
  
  /// Guardar refresh token
  Future<void> saveRefreshToken(String token) async {
    try {
      await _secureStorage.write(key: _refreshTokenKey, value: token);
      AppLogger.info('Refresh token guardado correctamente', category: AppLogger.categoryAuth);
    } catch (e) {
      AppLogger.error('Error al guardar refresh token', error: e, category: AppLogger.categoryAuth);
      rethrow;
    }
  }
  
  /// Obtener refresh token
  Future<String?> getRefreshToken() async {
    try {
      return await _secureStorage.read(key: _refreshTokenKey);
    } catch (e) {
      AppLogger.error('Error al leer refresh token', error: e, category: AppLogger.categoryAuth);
      return null;
    }
  }
  
  // =================== USER DATA ===================
  
  /// Guardar información del usuario
  Future<void> saveUserData({
    required String userId,
    required String email,
    required String role,
  }) async {
    try {
      await Future.wait([
        _secureStorage.write(key: _userIdKey, value: userId),
        _secureStorage.write(key: _userEmailKey, value: email),
        _secureStorage.write(key: _userRoleKey, value: role),
      ]);
      AppLogger.info('Datos de usuario guardados: $userId, $email, $role', 
        category: AppLogger.categoryAuth);
    } catch (e) {
      AppLogger.error('Error al guardar datos de usuario', error: e, 
        category: AppLogger.categoryAuth);
      rethrow;
    }
  }
  
  /// Obtener user ID
  Future<String?> getUserId() async {
    try {
      return await _secureStorage.read(key: _userIdKey);
    } catch (e) {
      AppLogger.error('Error al leer user ID', error: e, category: AppLogger.categoryAuth);
      return null;
    }
  }
  
  /// Obtener email del usuario
  Future<String?> getUserEmail() async {
    try {
      return await _secureStorage.read(key: _userEmailKey);
    } catch (e) {
      AppLogger.error('Error al leer user email', error: e, category: AppLogger.categoryAuth);
      return null;
    }
  }
  
  /// Obtener rol del usuario
  Future<String?> getUserRole() async {
    try {
      return await _secureStorage.read(key: _userRoleKey);
    } catch (e) {
      AppLogger.error('Error al leer user role', error: e, category: AppLogger.categoryAuth);
      return null;
    }
  }
  
  // =================== TOKENS MANAGEMENT ===================
  
  /// Guardar ambos tokens de una vez (llamado después del login o refresh)
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    try {
      await Future.wait([
        saveAccessToken(accessToken),
        saveRefreshToken(refreshToken),
      ]);
      AppLogger.info('Tokens guardados correctamente', category: AppLogger.categoryAuth);
    } catch (e) {
      AppLogger.error('Error al guardar tokens', error: e, category: AppLogger.categoryAuth);
      rethrow;
    }
  }
  
  /// Limpiar todos los datos (logout)
  Future<void> clearAll() async {
    try {
      await _secureStorage.deleteAll();
      AppLogger.info('Todos los datos de autenticación eliminados', 
        category: AppLogger.categoryAuth);
    } catch (e) {
      AppLogger.error('Error al limpiar datos de autenticación', error: e, 
        category: AppLogger.categoryAuth);
      rethrow;
    }
  }
  
  /// Verificar si el usuario está autenticado (tiene tokens)
  Future<bool> isAuthenticated() async {
    try {
      final hasToken = await hasAccessToken();
      final hasRefresh = await getRefreshToken() != null;
      return hasToken && hasRefresh;
    } catch (e) {
      AppLogger.error('Error al verificar autenticación', error: e, 
        category: AppLogger.categoryAuth);
      return false;
    }
  }
}
