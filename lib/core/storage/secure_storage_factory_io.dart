/// Implementación para plataformas nativas (Android, iOS, Desktop)
library;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'secure_storage_interface.dart';
import 'secure_storage_mobile.dart';

/// Crea una instancia de SecureStorage para plataformas nativas
SecureStorageInterface createSecureStorage() {
  return SecureStorageMobile(const FlutterSecureStorage());
}
