# 🏗️ Arquitectura Multiplataforma - Sistema de Almacenamiento Seguro

## 📋 Resumen

Este documento explica cómo se implementó el **patrón de imports condicionales** para soportar diferentes plataformas (Web, iOS, Android, Desktop) sin conflictos de compilación.

---

## ❌ Problema Original

### Error en Móvil
```
Error: Dart library 'dart:html' is not available on this platform.
```

**Causa**: El código estaba importando `dart:html` (solo Web) en plataformas móviles.

---

## ✅ Solución Implementada

### Patrón de Stub Files

Flutter recomienda usar **imports condicionales** con archivos stub:

```
lib/core/storage/
├── secure_storage_interface.dart       # Contrato abstracto
├── secure_storage_mobile.dart          # Implementación móvil
├── secure_storage_web.dart             # Implementación web
├── secure_storage_factory.dart         # Factory con imports condicionales
├── secure_storage_factory_stub.dart    # Stub (nunca se ejecuta)
├── secure_storage_factory_io.dart      # Factory para móvil
└── secure_storage_factory_web.dart     # Factory para web
```

---

## 🔧 Cómo Funciona

### 1. **secure_storage_factory.dart**
```dart
// Solo EXPORTA, no importa directamente las implementaciones
export 'secure_storage_factory_stub.dart'
    if (dart.library.io) 'secure_storage_factory_io.dart'
    if (dart.library.html) 'secure_storage_factory_web.dart';
```

**Comportamiento**:
- En **móvil**: Carga `secure_storage_factory_io.dart`
- En **web**: Carga `secure_storage_factory_web.dart`
- El compilador **ignora** el código de las otras plataformas

### 2. **secure_storage_factory_io.dart**
```dart
// Solo se compila en móvil
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'secure_storage_mobile.dart';

SecureStorageInterface createSecureStorage() {
  return SecureStorageMobile(const FlutterSecureStorage());
}
```

### 3. **secure_storage_factory_web.dart**
```dart
// Solo se compila en web
import 'secure_storage_web.dart';

SecureStorageInterface createSecureStorage() {
  return SecureStorageWeb();
}
```

### 4. **secure_storage_factory_stub.dart**
```dart
// Nunca se ejecuta, solo para el analizador
SecureStorageInterface createSecureStorage() {
  throw UnsupportedError('...');
}
```

---

## 🎯 Ventajas del Patrón

| Ventaja | Descripción |
|---------|-------------|
| ✅ **Compila en todas las plataformas** | Cada plataforma solo carga su código |
| ✅ **Sin imports problemáticos** | `dart:html` nunca se importa en móvil |
| ✅ **Mantiene Clean Architecture** | La capa de dominio sigue desacoplada |
| ✅ **Fácil de extender** | Para agregar Desktop, solo creas otro factory |

---

## 🧪 Cómo Usar

### En el Injector (DI)
```dart
// lib/core/di/injector.dart
import '../storage/secure_storage_factory.dart';

sl.registerLazySingleton<SecureStorageInterface>(
  () => createSecureStorage(), // ✅ Detecta automáticamente la plataforma
);
```

### En el Código de Negocio
```dart
// Cualquier capa puede usar la interfaz
class TokenStorage {
  final SecureStorageInterface _storage;
  
  TokenStorage(this._storage);
  
  Future<void> saveToken(String token) async {
    await _storage.write(key: 'access_token', value: token);
  }
}
```

---

## 📦 Plataformas Soportadas

| Plataforma | Implementación | Almacenamiento |
|------------|----------------|----------------|
| **Web** | `SecureStorageWeb` | `localStorage` del navegador |
| **Android** | `SecureStorageMobile` | Android Keystore |
| **iOS** | `SecureStorageMobile` | iOS Keychain |
| **Desktop** | `SecureStorageMobile` | Sistema de credenciales del OS |

---

## 🚀 Extensibilidad Futura

### Agregar Soporte para Desktop Linux
```dart
// 1. Crear secure_storage_factory_linux.dart
import 'secure_storage_mobile.dart';

SecureStorageInterface createSecureStorage() {
  return SecureStorageMobile(const FlutterSecureStorage());
}

// 2. Actualizar secure_storage_factory.dart
export 'secure_storage_factory_stub.dart'
    if (dart.library.io && Platform.isLinux) 'secure_storage_factory_linux.dart'
    if (dart.library.io) 'secure_storage_factory_io.dart'
    if (dart.library.html) 'secure_storage_factory_web.dart';
```

---

## 📚 Referencias

- [Flutter Conditional Imports](https://dart.dev/guides/libraries/create-library-packages#conditionally-importing-and-exporting-library-files)
- [Platform-Specific Code](https://docs.flutter.dev/platform-integration/platform-channels)
- [Clean Architecture in Flutter](https://resocoder.com/flutter-clean-architecture-tdd/)

---

## 🔍 Troubleshooting

### Error: "dart:html is not available"
✅ **Solución**: Verifica que `secure_storage_factory.dart` use `export`, NO `import`

### Error: "createSecureStorage() not found"
✅ **Solución**: Ejecuta `flutter clean && flutter pub get`

### Error en Web: "localStorage is not defined"
✅ **Solución**: Verifica que `secure_storage_web.dart` use `dart:html` correctamente

---

**Última actualización**: $(date)  
**Autor**: Sistema de Arquitectura Multiplataforma
