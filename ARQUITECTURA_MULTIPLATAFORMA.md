# 🌐 Arquitectura Multiplataforma - STROP App

## 📋 Visión General

Esta aplicación está diseñada para funcionar en **múltiples plataformas** con diferentes estrategias de almacenamiento:

### Plataformas Soportadas

| Plataforma | Base de Datos Local | Almacenamiento Seguro | Sincronización |
|------------|---------------------|----------------------|----------------|
| **Android** | ✅ Drift (SQLite) | ✅ Keystore | ✅ Offline-first |
| **iOS** | ✅ Drift (SQLite) | ✅ Keychain | ✅ Offline-first |
| **Web** | ❌ Solo API | ✅ localStorage | ❌ Solo online |
| **Desktop** | ❌ Solo API | ✅ localStorage | ❌ Solo online |

---

## 🏗️ Arquitectura por Capas

### 1️⃣ Core - Abstracción Multiplataforma

#### Almacenamiento Seguro (Tokens)

```dart
// Interfaz común
SecureStorageInterface
├── SecureStorageMobile (Keychain/Keystore)
└── SecureStorageWeb (localStorage)
```

**Archivos:**
- `lib/core/storage/secure_storage_interface.dart` - Contrato abstracto
- `lib/core/storage/secure_storage_mobile.dart` - Implementación móvil
- `lib/core/storage/secure_storage_web.dart` - Implementación web
- `lib/core/storage/secure_storage_factory.dart` - Factory pattern
- `lib/core/storage/token_storage.dart` - Servicio que usa la interfaz

#### Base de Datos Local (Drift)

```dart
AppDatabase (solo móvil)
├── Projects Table
└── Incidents Table
```

**Registrado solo cuando `!kIsWeb`:**
```dart
if (!kIsWeb) {
  final db = await AppDatabase.create();
  sl.registerSingleton<AppDatabase>(db);
}
```

---

### 2️⃣ Data - Fuentes de Datos

#### DataSources Locales (Offline)

Dos implementaciones por entidad:

**Real (Móvil):**
- `ProjectLocalDataSourceImpl` - Usa Drift
- `IncidentLocalDataSourceImpl` - Usa Drift

**Fake (Web):**
- `FakeLocalDataSource` - Retorna listas vacías
- `FakeIncidentLocalDataSource` - Retorna listas vacías

```dart
// En injector.dart
if (!kIsWeb) {
  sl.registerLazySingleton<ProjectLocalDataSource>(
    () => ProjectLocalDataSourceImpl(sl<AppDatabase>()),
  );
} else {
  sl.registerLazySingleton<ProjectLocalDataSource>(
    () => FakeLocalDataSource(),
  );
}
```

#### DataSources Remotos (API)

**Siempre disponibles** (todas las plataformas):
- `ProjectRemoteDataSource`
- `IncidentRemoteDataSource`
- `AuthRemoteDataSource`
- `DashboardDataSource`

---

### 3️⃣ Domain - Lógica de Negocio

**Sin dependencias de plataforma**. Los repositorios y casos de uso funcionan igual en todas las plataformas.

#### Repositorios

Los `RepositoryImpl` adaptan su comportamiento:

**En Móvil (offline-first):**
```dart
// Intenta obtener de API
try {
  final data = await remoteDataSource.getData();
  await localDataSource.cache(data); // Guarda en Drift
  return data;
} catch (e) {
  // Sin conexión → Lee de Drift
  return await localDataSource.getData();
}
```

**En Web (solo online):**
```dart
// Solo API, el localDataSource.cache() es no-op
return await remoteDataSource.getData();
```

---

### 4️⃣ Features - Presentación

#### Providers (Estado)

Los providers reciben `SyncService?` (nullable):

```dart
ProjectProvider(
  useCases...,
  syncService: kIsWeb ? null : sl<SyncService>(),
)
```

**En Móvil:**
- Escuchan `SyncService` para actualizaciones automáticas
- UI se actualiza cuando sync completa

**En Web:**
- `syncService` es `null`
- No hay sincronización automática (no es necesaria)

---

## 🔄 Flujo de Sincronización (Solo Móvil)

```
1. Usuario crea Project offline
   └─> ProjectLocalDataSource.saveProject(pendingSync: true)

2. Conexión detectada
   └─> SyncService.startMonitoring() detecta cambio

3. SyncService sincroniza
   ├─> ProjectRemoteDataSource.createProject(data)
   └─> ProjectLocalDataSource.markAsSynced(id)

4. SyncService notifica Providers
   └─> ProjectProvider._onSyncCompleted()
       └─> ProjectProvider._silentRefresh()
           └─> UI se actualiza automáticamente
```

---

## 🚀 Inyección de Dependencias

### Estrategia Condicional (`injector.dart`)

```dart
Future<void> setupDependencies() async {
  // ===== CORE =====
  
  // 1. Secure Storage (multiplataforma)
  sl.registerLazySingleton<SecureStorageInterface>(
    () => createSecureStorage(), // Factory elige implementación
  );
  
  // 2. Base de Datos (solo móvil)
  if (!kIsWeb) {
    final db = await AppDatabase.create();
    sl.registerSingleton<AppDatabase>(db);
  }
  
  // ===== DATA =====
  
  // 3. DataSources Locales (condicional)
  if (!kIsWeb) {
    sl.registerLazySingleton<ProjectLocalDataSource>(
      () => ProjectLocalDataSourceImpl(sl<AppDatabase>()),
    );
  } else {
    sl.registerLazySingleton<ProjectLocalDataSource>(
      () => FakeLocalDataSource(),
    );
  }
  
  // 4. DataSources Remotos (siempre)
  sl.registerLazySingleton<ProjectRemoteDataSource>(
    () => ProjectRemoteDataSourceImpl(sl<ApiClient>()),
  );
  
  // ===== SERVICES =====
  
  // 5. SyncService (solo móvil)
  if (!kIsWeb) {
    sl.registerLazySingleton<SyncService>(
      () => SyncService(/* dependencies */),
    );
  }
  
  // ===== PRESENTACIÓN =====
  
  // 6. Providers (condicional)
  sl.registerFactory(
    () => ProjectProvider(
      useCases...,
      syncService: kIsWeb ? null : sl<SyncService>(),
    ),
  );
}
```

---

## ⚙️ Configuración por Plataforma

### Móvil (Android/iOS)

#### `pubspec.yaml`
```yaml
dependencies:
  drift: ^latest
  sqlite3_flutter_libs: ^latest
  flutter_secure_storage: ^latest
  connectivity_plus: ^latest
```

#### Características:
- ✅ Base de datos SQLite con Drift
- ✅ Almacenamiento seguro nativo (Keychain/Keystore)
- ✅ Sincronización offline-first
- ✅ Detección de conectividad
- ✅ Cola de operaciones pendientes

---

### Web

#### `pubspec.yaml`
```yaml
dependencies:
  # NO incluye drift ni sqlite3
  flutter_secure_storage: ^latest  # Usa localStorage internamente
```

#### Características:
- ✅ Solo API REST
- ✅ Almacenamiento en localStorage (tokens)
- ❌ Sin base de datos local
- ❌ Sin sincronización offline
- ⚠️ Requiere conexión constante

---

## 🔒 Seguridad

### Almacenamiento de Tokens

| Plataforma | Mecanismo | Nivel de Seguridad |
|------------|-----------|-------------------|
| **Android** | EncryptedSharedPreferences | 🔒🔒🔒 Alto |
| **iOS** | Keychain | 🔒🔒🔒 Alto |
| **Web** | localStorage | 🔒 Medio |

### Recomendaciones para Web

1. **HTTPS obligatorio** - Siempre usar protocolo seguro
2. **Tokens con TTL corto** - Access token expira rápido
3. **Refresh token rotation** - Cambiar refresh token periódicamente
4. **HttpOnly cookies** - Considerar para mayor seguridad

---

## 🧪 Testing

### Unit Tests

```dart
// Test con implementación móvil
test('ProjectRepository guarda offline', () async {
  final repo = ProjectRepositoryImpl(
    remoteDataSource: mockRemote,
    localDataSource: ProjectLocalDataSourceImpl(mockDb),
    networkInfo: mockNetwork,
  );
  // ...
});

// Test con implementación web
test('ProjectRepository solo usa API', () async {
  final repo = ProjectRepositoryImpl(
    remoteDataSource: mockRemote,
    localDataSource: FakeLocalDataSource(), // ← Fake
    networkInfo: mockNetwork,
  );
  // ...
});
```

---

## 📱 Ejecución

### Móvil
```bash
# Android
flutter run -d android

# iOS
flutter run -d ios
```

### Web
```bash
# Chrome
flutter run -d chrome

# Build para producción
flutter build web
```

---

## 🐛 Debugging

### Móvil
- ✅ Logs muestran sincronización: `"🔄 2/2 items synced"`
- ✅ Puedes ver la DB con herramientas SQLite
- ✅ Simula offline con modo avión

### Web
- ✅ Inspecciona localStorage en DevTools
- ✅ Network tab muestra todas las peticiones API
- ⚠️ No hay logs de sincronización (porque no existe)

---

## 🎯 Ventajas de Esta Arquitectura

1. **✅ Clean Architecture** - Separación clara de responsabilidades
2. **✅ SOLID** - Principio de Inversión de Dependencias
3. **✅ Multiplataforma** - Una base de código para todas las plataformas
4. **✅ Testeable** - Fácil mockear implementaciones
5. **✅ Mantenible** - Cambios localizados, no hay spaghetti code
6. **✅ Escalable** - Agregar plataformas es trivial

---

## 🔮 Futuro: Agregar Desktop

```dart
// En secure_storage_factory.dart
SecureStorageInterface createSecureStorage() {
  if (kIsWeb) {
    return SecureStorageWeb();
  } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
    return SecureStorageDesktop(); // ← Nueva implementación
  } else {
    return SecureStorageMobile(const FlutterSecureStorage());
  }
}
```

**Opciones para Desktop:**
- `flutter_secure_storage` también funciona en Desktop
- O usar `shared_preferences` con encriptación
- O crear implementación con `path_provider` + encriptación personalizada

---

## 📚 Referencias

- [Clean Architecture by Uncle Bob](https://blog.cleancoder.com/uncle-bob/2012/08/13/the-clean-architecture.html)
- [Drift Documentation](https://drift.simonbinder.eu/)
- [Flutter Platform Channels](https://docs.flutter.dev/development/platform-integration/platform-channels)
- [SOLID Principles](https://en.wikipedia.org/wiki/SOLID)
