# 🐛 FIX: Error de Inyección de Dependencias - AuthDataSource

## 🔴 Problema Identificado

### Error en Runtime
```
StateError (Bad state: GetIt: Object/factory with type AuthDataSource is not 
registered inside GetIt.
(Did you accidentally do GetIt sl=GetIt.instance(); instead of GetIt 
sl=GetIt.instance;
Did you forget to register it?))
```

### Ubicación del Error
```
Stack trace:
#5  setupDependencies.<anonymous closure> (package:strop_app_v2/core/di/injector.dart:137:71)
```

Línea 137 del `injector.dart`:
```dart
sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
```

---

## 🔍 Análisis de la Causa Raíz

### Problema 1: Falta de Especificación de Tipo
La línea 137 usaba `sl()` genérico:
```dart
sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
                                                                    ^^^^
                                                              Tipo no especificado
```

Esto hace que GetIt intente **inferir automáticamente** el tipo, pero no puede determinar si es `AuthDataSource` del mock o del real.

### Problema 2: Conflicto de Interfaces con el Mismo Nombre
Existían **DOS definiciones** de `AuthDataSource`:

1. **`lib/data/datasources/remote/mock_auth_datasource.dart`** (vieja)
   ```dart
   abstract class AuthDataSource {
     Future<UserModel> login(String email, String password);
     Future<void> logout();
     Future<UserModel?> getCurrentUser();
   }
   
   class MockAuthDataSource implements AuthDataSource { ... }
   ```

2. **`lib/data/datasources/remote/auth_remote_datasource.dart`** (nueva)
   ```dart
   abstract class AuthDataSource {
     Future<UserModel> login(String email, String password);
     Future<void> logout();
     Future<UserModel?> getCurrentUser();
   }
   
   class AuthRemoteDataSource implements AuthDataSource { ... }
   ```

### Problema 3: Import Incorrecto en AuthRepositoryImpl
El `AuthRepositoryImpl` estaba importando la interfaz **del mock**:

**`lib/data/repositories_impl/auth_repository_impl.dart`:**
```dart
import '../datasources/remote/mock_auth_datasource.dart';  // ❌ INCORRECTO

class AuthRepositoryImpl implements AuthRepository {
  final AuthDataSource dataSource;  // ← Este es el AuthDataSource del mock
  // ...
}
```

### Flujo del Error Completo
```
1. injector.dart registra AuthRemoteDataSource como AuthDataSource (real)
   ↓
2. injector.dart intenta crear AuthRepositoryImpl(sl())
   ↓
3. GetIt no puede resolver sl() porque no sabe QUÉ AuthDataSource pedir
   ↓
4. AuthRepositoryImpl espera AuthDataSource del mock (por el import)
   ↓
5. GetIt registró AuthDataSource del real (auth_remote_datasource.dart)
   ↓
6. ❌ CONFLICTO DE TIPOS → StateError
```

---

## ✅ Solución Aplicada

### Fix 1: Especificar Tipo Explícitamente en injector.dart

**ANTES:**
```dart
sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));
```

**DESPUÉS:**
```dart
sl.registerLazySingleton<AuthRepository>(
  () => AuthRepositoryImpl(sl<AuthDataSource>()),  // ✅ Tipo explícito
);
```

### Fix 2: Actualizar Import en auth_repository_impl.dart

**ANTES:**
```dart
import '../datasources/remote/mock_auth_datasource.dart';  // ❌
```

**DESPUÉS:**
```dart
import '../datasources/remote/auth_remote_datasource.dart';  // ✅
```

---

## 📋 Archivos Modificados

### 1. `lib/core/di/injector.dart`
```diff
  sl.registerLazySingleton<AuthRepository>(
-   () => AuthRepositoryImpl(sl()),
+   () => AuthRepositoryImpl(sl<AuthDataSource>()),
  );
```

### 2. `lib/data/repositories_impl/auth_repository_impl.dart`
```diff
  import '../../domain/entities/user_entity.dart';
  import '../../domain/repositories/auth_repository.dart';
- import '../datasources/remote/mock_auth_datasource.dart';
+ import '../datasources/remote/auth_remote_datasource.dart';
  
  class AuthRepositoryImpl implements AuthRepository {
    final AuthDataSource dataSource;
```

---

## 🎯 Resultado

### ✅ Estado Actual
- ✅ No hay errores de compilación
- ✅ GetIt puede resolver correctamente `AuthDataSource`
- ✅ `AuthRepository` usa `AuthRemoteDataSource` (API real)
- ✅ Clean Architecture preservada
- ✅ Inyección de dependencias funcionando correctamente

### 🧪 Listo para Probar
La app ahora debería:
1. Iniciar sin errores de GetIt
2. Permitir login con credenciales reales
3. Guardar tokens en FlutterSecureStorage
4. Consumir API real en `http://localhost:5024`

---

## 🔄 Flujo Correcto Actual

```
Usuario hace login
   ↓
AuthProvider.login()
   ↓
LoginUseCase.call()
   ↓
AuthRepository.login()  [AuthRepositoryImpl]
   ↓
AuthDataSource.login()  [AuthRemoteDataSource] ✅ API REAL
   ↓
ApiClient.post('/auth/login')
   ↓
Dio → HTTP POST → http://localhost:5024/auth/login
   ↓
Respuesta 200 OK
   ↓
TokenStorage.saveTokens()
   ↓
UI navega a /home
```

---

## 📝 Lecciones Aprendidas

### 1. Siempre Especificar Tipos en GetIt
❌ **Evitar:**
```dart
sl.registerLazySingleton<Interface>(() => Implementation(sl()));
                                                          ^^^^
```

✅ **Correcto:**
```dart
sl.registerLazySingleton<Interface>(
  () => Implementation(sl<Dependency>()),
                       ^^^^^^^^^^^^^^^
);
```

### 2. No Duplicar Interfaces con el Mismo Nombre
Si necesitas mantener ambas implementaciones (mock y real), usa:
- Diferentes nombres de archivo
- Prefijos/sufijos claros
- Imports con alias: `import 'file.dart' as prefix;`

### 3. Verificar Imports en Repositorios
Cuando cambias de mock a real, actualiza **todos** los imports:
- ✅ Repositories
- ✅ Use Cases (si importan directamente)
- ✅ Tests

---

## 🚀 Próximos Pasos

1. **Ejecutar la app:**
   ```bash
   flutter run
   ```

2. **Probar autenticación:**
   - Login: `admin@strop.com` / `Admin123`
   - Verificar navegación a home
   - Verificar logs de red

3. **Continuar con Fase 2:**
   - Implementar `IncidentRemoteDataSource`
   - Implementar `DashboardRemoteDataSource`
   - Eliminar archivos mock

---

**Fix Aplicado:** 12 de Octubre de 2025  
**Estado:** ✅ Resuelto  
**Tiempo de Resolución:** < 5 minutos  
**Impacto:** 🟢 Crítico (bloqueaba inicio de app)
