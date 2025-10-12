# 📡 ESPECIFICACIÓN COMPLETA DE API REST PARA STROP APP

## 📋 TABLA DE CONTENIDOS

1. [Contexto y Objetivos](#1-contexto-y-objetivos)
2. [Arquitectura de Integración API-Drift](#2-arquitectura-de-integración-api-drift)
3. [Flujo de Sincronización Offline/Online](#3-flujo-de-sincronización-offlineonline)
4. [Especificación de Endpoints](#4-especificación-de-endpoints)
5. [Modelos de Datos](#5-modelos-de-datos)
6. [Gestión de UUIDs y Timestamps](#6-gestión-de-uuids-y-timestamps)
7. [Manejo de Errores](#7-manejo-de-errores)
8. [Consideraciones de Seguridad](#8-consideraciones-de-seguridad)
9. [Plan de Implementación](#9-plan-de-implementación)

---

## 1. CONTEXTO Y OBJETIVOS

### 🎯 Propósito de la API

Esta API REST sustituirá completamente a los **MockDataSources** actuales, proporcionando persistencia real de datos en el servidor. La API debe ser diseñada específicamente para soportar la estrategia **Offline-First** implementada en la aplicación Flutter.

### 📱 Características de la App Flutter

- **Arquitectura:** Clean Architecture con separación de capas (Domain, Data, Presentation)
- **Persistencia Local:** Drift (SQLite) para almacenamiento offline
- **Persistencia Remota:** API REST (a implementar)
- **Gestión de Estado:** Provider con ChangeNotifier
- **Sincronización:** Automática y manual con manejo de conflictos
- **Generación de IDs:** UUIDs v4 generados por el cliente

### 🔄 Estrategia Offline-First

La aplicación sigue este flujo:

1. **Escritura:** SIEMPRE guarda primero en Drift (local)
2. **Sincronización:** Intenta enviar a la API si hay conexión
3. **Lectura:** Lee desde Drift (fuente de verdad)
4. **Merge Inteligente:** Protege datos locales pendientes al sincronizar con servidor

---

## 2. ARQUITECTURA DE INTEGRACIÓN API-DRIFT

### 🏗️ Capas de la Aplicación

```
┌─────────────────────────────────────────────────────────────┐
│                    PRESENTATION LAYER                        │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐            │
│  │  Screens   │  │  Widgets   │  │  Providers │            │
│  └──────┬─────┘  └────────────┘  └──────┬─────┘            │
│         │                                 │                  │
└─────────┼─────────────────────────────────┼──────────────────┘
          │ usa                      llama  │
┌─────────▼─────────────────────────────────▼──────────────────┐
│                     DOMAIN LAYER                              │
│  ┌────────────┐  ┌────────────┐  ┌────────────┐            │
│  │  Entities  │  │  UseCases  │  │Repositories│            │
│  │            │  │            │  │(interfaces)│            │
│  └────────────┘  └────────────┘  └──────┬─────┘            │
│                                           │                  │
└───────────────────────────────────────────┼──────────────────┘
                                    implementa
┌───────────────────────────────────────────▼──────────────────┐
│                      DATA LAYER                               │
│  ┌──────────────────────────────────────────────────┐        │
│  │         RepositoryImpl (Coordinador)             │        │
│  │  - Decide Online/Offline                         │        │
│  │  - Coordina Local + Remote DataSources           │        │
│  │  - Maneja merge inteligente                      │        │
│  └──────┬─────────────────────────────────┬─────────┘        │
│         │                                  │                  │
│  ┌──────▼──────────┐            ┌─────────▼────────┐        │
│  │ LocalDataSource │            │ RemoteDataSource │        │
│  │   (Drift)       │            │   (API REST)     │        │
│  └─────────────────┘            └──────────────────┘        │
│         │                                  │                  │
└─────────┼──────────────────────────────────┼──────────────────┘
          │                                  │
    ┌─────▼──────┐                   ┌──────▼──────┐
    │   SQLite   │                   │  API Server │
    │  (Drift)   │                   │ (PostgreSQL)│
    └────────────┘                   └─────────────┘
```

### 🔄 Flujo de Datos: Crear Proyecto

```
Usuario → Screen → Provider → UseCase → Repository
                                            │
                                  ┌─────────┴─────────┐
                                  │                   │
                            PASO 1: Local      PASO 2: Remote
                                  │                   │
                          ┌───────▼────────┐  ┌──────▼───────┐
                          │ Drift INSERT   │  │ POST /api/   │
                          │ pendingSync=true│ │  projects    │
                          └───────┬────────┘  └──────┬───────┘
                                  │                   │
                                  │          ┌────────▼────────┐
                                  │          │  ¿Éxito?        │
                                  │          └────┬───────┬────┘
                                  │             SÍ│      │NO
                                  │          ┌────▼──┐   │
                                  │          │UPDATE │   │
                                  │          │Drift: │   │
                                  │          │pending│   │
                                  │          │=false │   │
                                  │          └───────┘   │
                                  │                      │
                                  └──────────────────────┘
                                            │
                                  ┌─────────▼──────────┐
                                  │ Provider actualiza │
                                  │ notifyListeners()  │
                                  └─────────┬──────────┘
                                            │
                                      ┌─────▼──────┐
                                      │ UI refresh │
                                      └────────────┘
```

### 🔄 Flujo de Datos: Obtener Proyectos

```
Usuario → Screen → Provider → UseCase → Repository
                                            │
                                  ┌─────────▼─────────┐
                                  │ ¿Hay conexión?    │
                                  └─────┬──────┬──────┘
                                     SÍ│      │NO
                          ┌────────────┘      └──────────────┐
                          │                                  │
                  ┌───────▼────────┐                ┌───────▼────────┐
                  │ GET /api/      │                │ SELECT * FROM  │
                  │   projects     │                │   projects     │
                  └───────┬────────┘                └───────┬────────┘
                          │                                  │
                  ┌───────▼────────┐                         │
                  │ Merge          │                         │
                  │ Inteligente:   │                         │
                  │ 1. DELETE sync │                         │
                  │ 2. PROTEGE     │                         │
                  │    pending     │                         │
                  │ 3. INSERT      │                         │
                  │    servidor    │                         │
                  └───────┬────────┘                         │
                          │                                  │
                  ┌───────▼────────┐                ┌───────▼────────┐
                  │ SELECT * FROM  │                │ Retorna datos  │
                  │   projects     │                │   locales      │
                  └───────┬────────┘                └───────┬────────┘
                          │                                  │
                          └──────────────┬───────────────────┘
                                         │
                               ┌─────────▼──────────┐
                               │ Provider actualiza │
                               │ notifyListeners()  │
                               └─────────┬──────────┘
                                         │
                                   ┌─────▼──────┐
                                   │ UI refresh │
                                   └────────────┘
```

---

## 3. FLUJO DE SINCRONIZACIÓN OFFLINE/ONLINE

### 📝 Campos de Sincronización en Drift

Cada tabla en Drift incluye estos campos automáticos:

```sql
CREATE TABLE projects (
    -- Datos del negocio
    id TEXT PRIMARY KEY,
    name TEXT NOT NULL,
    location TEXT NOT NULL,
    start_date INTEGER NOT NULL,  -- DateTime como timestamp
    end_date INTEGER NOT NULL,
    
    -- Campos de sincronización (gestionados por Drift)
    pending_sync INTEGER NOT NULL DEFAULT 1,  -- bool: true=pendiente
    created_at INTEGER NOT NULL,              -- DateTime generado por Drift
    last_modified_at INTEGER NOT NULL,        -- DateTime generado por Drift
    synced_at INTEGER                         -- DateTime nullable
);
```

### 🔄 Estados de Sincronización

| Estado | pendingSync | syncedAt | Descripción |
|--------|-------------|----------|-------------|
| **Creado Offline** | `true` | `null` | Proyecto creado sin conexión |
| **Pendiente** | `true` | `null` | API falló al sincronizar |
| **Sincronizado** | `false` | `DateTime` | Confirmado por servidor |
| **Del Servidor** | `false` | `DateTime` | Obtenido del servidor |

### 🎯 Lógica del Merge Inteligente

Cuando se obtienen proyectos del servidor:

```dart
// 1. Extraer IDs del servidor
final remoteIds = serverProjects.map((p) => p.id).toList();

// 2. Obtener proyectos locales pendientes
final pendingLocal = await drift.getPendingProjects();

// 3. Identificar proyectos solo locales (no en servidor)
final localOnly = pendingLocal.where((p) => 
  !remoteIds.contains(p.id)
).toList();

// 4. BORRAR proyectos sincronizados o del servidor
await drift.delete(projects).where((tbl) => 
  tbl.pendingSync.equals(false) |  // Sincronizados
  tbl.id.isIn(remoteIds)           // Del servidor (actualizar)
).go();

// 5. INSERTAR proyectos del servidor
for (final serverProject in serverProjects) {
  await drift.insert(projects).insert(
    serverProject,
    mode: InsertMode.insertOrReplace,
  );
}

// 6. PROTEGER proyectos locales pendientes
for (final localProject in localOnly) {
  await drift.insert(projects).insert(
    localProject,
    mode: InsertMode.insertOrReplace,
  );
}
```

**Resultado:** Los proyectos locales pendientes NUNCA se borran.

---

## 4. ESPECIFICACIÓN DE ENDPOINTS

### 🌐 Base URL

```
https://api.strop.com/v1
```

### 🔐 Autenticación

Todos los endpoints (excepto `/auth/login`) requieren:

```http
Authorization: Bearer {jwt_token}
```

---

## 4.1. AUTENTICACIÓN

### 🔓 POST `/auth/login`

**Propósito:** Autenticar usuario y obtener token JWT.

**Request Body:**
```typescript
{
  email: string,        // Enviado por la app
  password: string      // Enviado por la app
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    user: {
      id: string,            // Generado por BD (UUID)
      name: string,          // De BD
      email: string,         // De BD
      role: "admin" | "superintendent" | "resident" | "cabo"  // De BD
    },
    tokens: {
      accessToken: string,   // Generado por servidor (JWT)
      refreshToken: string,  // Generado por servidor
      expiresIn: number      // Generado por servidor (segundos)
    }
  }
}
```

**Response 401 Unauthorized:**
```typescript
{
  success: false,
  error: {
    code: "INVALID_CREDENTIALS",
    message: "Email o contraseña incorrectos"
  }
}
```

**Datos Gestionados por:**
- **App envía:** `email`, `password`
- **BD genera:** `id` (UUID del usuario), `name`, `role`
- **Servidor genera:** `accessToken`, `refreshToken`, `expiresIn`

**Persistencia:**
- **Drift:** No persiste credenciales (solo token en memoria/secure storage)
- **API:** Verifica contra tabla `users` en BD

---

### 🚪 POST `/auth/logout`

**Propósito:** Cerrar sesión e invalidar token.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Request Body:** Ninguno

**Response 200 OK:**
```typescript
{
  success: true,
  message: "Sesión cerrada correctamente"
}
```

**Datos Gestionados por:**
- **App envía:** Token en header
- **Servidor:** Invalida token (blacklist o Redis)

---

### 👤 GET `/auth/me`

**Propósito:** Obtener información del usuario autenticado.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,        // De BD
    name: string,      // De BD
    email: string,     // De BD
    role: "admin" | "superintendent" | "resident" | "cabo"  // De BD
  }
}
```

**Datos Gestionados por:**
- **Servidor:** Extrae `user_id` del JWT y consulta BD

---

### 🔄 POST `/auth/refresh`

**Propósito:** Renovar token expirado.

**Request Body:**
```typescript
{
  refreshToken: string  // Enviado por app
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    accessToken: string,  // Nuevo JWT generado por servidor
    expiresIn: number     // Generado por servidor
  }
}
```

---

## 4.2. PROYECTOS

### 📋 GET `/projects`

**Propósito:** Obtener lista de todos los proyectos del usuario.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Query Parameters (Opcionales):**
```
?page=1
&limit=50
&status=active|completed|all
&sortBy=startDate|endDate|name
&order=asc|desc
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    projects: [
      {
        id: string,                  // UUID de BD
        name: string,                // De BD
        location: string,            // De BD
        startDate: string,           // ISO 8601 de BD
        endDate: string,             // ISO 8601 de BD
        status: "active" | "completed" | "cancelled",  // De BD
        createdAt: string,           // ISO 8601 generado por BD
        updatedAt: string            // ISO 8601 generado por BD
      }
    ],
    pagination: {
      total: number,      // Calculado por BD (COUNT)
      page: number,       // Del query param
      limit: number,      // Del query param
      totalPages: number  // Calculado: ceil(total/limit)
    }
  }
}
```

**Datos Gestionados por:**
- **BD genera:** Todos los datos (excepto paginación)
- **Servidor calcula:** `pagination.total`, `pagination.totalPages`
- **Drift almacena:** Todos los campos de `projects` + campos de sync

**Interacción Drift:**
```dart
// Después de recibir respuesta:
await localDataSource.cacheProjects(
  response.data.projects,
  fromRemote: true  // Activa merge inteligente
);
```

---

### 📄 GET `/projects/{projectId}`

**Propósito:** Obtener detalles de un proyecto específico.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,
    name: string,
    location: string,
    startDate: string,       // ISO 8601
    endDate: string,         // ISO 8601
    status: "active" | "completed" | "cancelled",
    description: string,     // De BD (nullable)
    budget: number,          // De BD (nullable)
    createdBy: {             // JOIN con tabla users
      id: string,
      name: string
    },
    incidentsCount: number,  // COUNT de tabla incidents
    createdAt: string,       // ISO 8601
    updatedAt: string        // ISO 8601
  }
}
```

**Response 404 Not Found:**
```typescript
{
  success: false,
  error: {
    code: "PROJECT_NOT_FOUND",
    message: "Proyecto no encontrado"
  }
}
```

**Datos Gestionados por:**
- **BD:** Todos los campos base
- **BD (JOIN):** `createdBy` (de tabla `users`)
- **BD (COUNT):** `incidentsCount`

---

### ➕ POST `/projects`

**Propósito:** Crear nuevo proyecto.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  id: string,          // UUID generado por APP (cliente)
  name: string,        // Enviado por APP
  location: string,    // Enviado por APP
  startDate: string,   // ISO 8601 enviado por APP
  endDate: string,     // ISO 8601 enviado por APP
  description?: string,// Enviado por APP (opcional)
  budget?: number      // Enviado por APP (opcional)
}
```

**Response 201 Created:**
```typescript
{
  success: true,
  data: {
    id: string,            // El mismo UUID enviado por cliente
    name: string,
    location: string,
    startDate: string,
    endDate: string,
    status: "active",      // Valor por defecto de BD
    description: string,
    budget: number,
    createdBy: {
      id: string,          // Extraído del JWT
      name: string         // De BD (JOIN)
    },
    createdAt: string,     // Generado por BD (CURRENT_TIMESTAMP)
    updatedAt: string      // Generado por BD (CURRENT_TIMESTAMP)
  }
}
```

**Response 400 Bad Request:**
```typescript
{
  success: false,
  error: {
    code: "VALIDATION_ERROR",
    message: "Datos inválidos",
    details: {
      name: ["El nombre es requerido"],
      startDate: ["Debe ser posterior a hoy"]
    }
  }
}
```

**Response 409 Conflict:**
```typescript
{
  success: false,
  error: {
    code: "PROJECT_ALREADY_EXISTS",
    message: "Ya existe un proyecto con ese ID",
    details: {
      existingProject: {
        id: string,
        name: string,
        createdAt: string
      }
    }
  }
}
```

**Flujo en la App:**

```dart
// 1. Generar UUID
final projectId = Uuid().v4();

// 2. Guardar en Drift PRIMERO
await localDataSource.saveProject(
  Project(id: projectId, name: 'Nuevo', ...),
  pendingSync: true  // Marcado como pendiente
);

// 3. Intentar enviar a API
try {
  final response = await remoteDataSource.createProject(project);
  
  // 4. Si éxito: marcar como sincronizado
  await localDataSource.markAsSynced(projectId);
  
} catch (e) {
  // 5. Si falla: queda pendiente (no lanzar error)
  // Se sincronizará después automáticamente
}
```

**Datos Gestionados por:**
- **APP genera:** `id` (UUID v4)
- **APP envía:** `name`, `location`, `startDate`, `endDate`, `description`, `budget`
- **BD genera:** `status` (default: 'active'), `createdAt`, `updatedAt`
- **BD extrae:** `createdBy.id` del JWT
- **Drift almacena:** Proyecto completo + campos de sync

---

### ✏️ PUT `/projects/{projectId}`

**Propósito:** Actualizar proyecto existente.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  name?: string,        // Opcional
  location?: string,    // Opcional
  startDate?: string,   // ISO 8601, opcional
  endDate?: string,     // ISO 8601, opcional
  status?: "active" | "completed" | "cancelled",  // Opcional
  description?: string, // Opcional
  budget?: number       // Opcional
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,
    name: string,
    location: string,
    startDate: string,
    endDate: string,
    status: string,
    updatedAt: string  // Actualizado automáticamente por BD
  }
}
```

**Response 404 Not Found:**
```typescript
{
  success: false,
  error: {
    code: "PROJECT_NOT_FOUND",
    message: "Proyecto no encontrado"
  }
}
```

**Datos Gestionados por:**
- **APP envía:** Campos a actualizar
- **BD actualiza:** `updatedAt` automáticamente (TRIGGER o default)

---

### 🗑️ DELETE `/projects/{projectId}`

**Propósito:** Eliminar proyecto.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Response 200 OK:**
```typescript
{
  success: true,
  message: "Proyecto eliminado correctamente"
}
```

**Response 409 Conflict:**
```typescript
{
  success: false,
  error: {
    code: "PROJECT_HAS_INCIDENTS",
    message: "No se puede eliminar un proyecto con incidencias activas",
    details: {
      incidentsCount: number
    }
  }
}
```

**Datos Gestionados por:**
- **BD verifica:** COUNT de incidents asociadas
- **BD ejecuta:** DELETE CASCADE o restricción

---

## 4.3. INCIDENCIAS

### 📋 GET `/projects/{projectId}/incidents`

**Propósito:** Listar incidencias de un proyecto.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Query Parameters (Opcionales):**
```
?status=open|assigned|closed|all
&page=1
&limit=50
&assignedTo={userId}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    incidents: [
      {
        id: string,                        // UUID de BD
        projectId: string,                 // De BD
        description: string,               // De BD
        author: string,                    // De BD
        reportedDate: string,              // ISO 8601 de BD
        status: "open" | "assigned" | "closed",  // De BD
        imageUrls: string[],               // Array JSON de BD
        assignedTo: string | null,         // De BD (nombre usuario)
        assignedToId: string | null,       // De BD (ID usuario)
        closingNote: string | null,        // De BD
        createdAt: string,                 // ISO 8601 de BD
        updatedAt: string                  // ISO 8601 de BD
      }
    ],
    pagination: {
      total: number,
      page: number,
      limit: number,
      totalPages: number
    }
  }
}
```

**Datos Gestionados por:**
- **BD:** Todos los campos de incidencias
- **BD (JOIN):** `assignedTo` (nombre del usuario asignado)

---

### 📄 GET `/incidents/{incidentId}`

**Propósito:** Obtener detalles de una incidencia.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,
    projectId: string,
    projectName: string,        // JOIN con tabla projects
    description: string,
    author: string,
    reportedDate: string,       // ISO 8601
    status: "open" | "assigned" | "closed",
    imageUrls: string[],
    assignedTo: string | null,
    assignedToId: string | null,
    closingNote: string | null,
    createdAt: string,
    updatedAt: string
  }
}
```

**Response 404 Not Found:**
```typescript
{
  success: false,
  error: {
    code: "INCIDENT_NOT_FOUND",
    message: "Incidencia no encontrada"
  }
}
```

---

### ➕ POST `/projects/{projectId}/incidents`

**Propósito:** Crear nueva incidencia.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  id: string,              // UUID generado por APP
  description: string,     // Enviado por APP
  author: string,          // Enviado por APP (nombre del usuario)
  reportedDate: string,    // ISO 8601 enviado por APP
  imageUrls?: string[]     // Enviado por APP (opcional)
}
```

**Response 201 Created:**
```typescript
{
  success: true,
  data: {
    id: string,              // El mismo UUID enviado
    projectId: string,       // Del path param
    description: string,
    author: string,
    reportedDate: string,
    status: "open",          // Valor por defecto de BD
    imageUrls: string[],
    assignedTo: null,
    assignedToId: null,
    closingNote: null,
    createdAt: string,       // Generado por BD
    updatedAt: string        // Generado por BD
  }
}
```

**Response 400 Bad Request:**
```typescript
{
  success: false,
  error: {
    code: "VALIDATION_ERROR",
    message: "Datos inválidos",
    details: {
      description: ["La descripción es requerida"]
    }
  }
}
```

**Flujo en la App:**

```dart
// Similar a proyectos:
// 1. UUID generado por cliente
// 2. Guardar en Drift primero
// 3. Intentar enviar a API
// 4. Si éxito: marcar como sincronizado
// 5. Si falla: queda pendiente
```

**Datos Gestionados por:**
- **APP genera:** `id` (UUID v4)
- **APP envía:** `description`, `author`, `reportedDate`, `imageUrls`
- **BD genera:** `status` ('open'), `createdAt`, `updatedAt`
- **BD asigna:** `projectId` del path param

---

### 🔄 PATCH `/incidents/{incidentId}/assign`

**Propósito:** Asignar incidencia a un usuario.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  assignedToId: string  // UUID del usuario, enviado por APP
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,
    status: "assigned",        // Actualizado por BD
    assignedTo: string,        // Obtenido por BD (JOIN users)
    assignedToId: string,      // Del request
    updatedAt: string          // Actualizado por BD
  }
}
```

**Response 404 Not Found:**
```typescript
{
  success: false,
  error: {
    code: "INCIDENT_NOT_FOUND" | "USER_NOT_FOUND",
    message: "Incidencia/Usuario no encontrado"
  }
}
```

**Datos Gestionados por:**
- **APP envía:** `assignedToId`
- **BD actualiza:** `status` = 'assigned', `assignedToId`, `updatedAt`
- **BD obtiene:** `assignedTo` (nombre) via JOIN con tabla users

---

### ✅ PATCH `/incidents/{incidentId}/close`

**Propósito:** Cerrar incidencia con nota.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  closingNote: string  // Enviado por APP
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    id: string,
    status: "closed",         // Actualizado por BD
    closingNote: string,      // Del request
    closedBy: {               // Extraído del JWT + JOIN
      id: string,
      name: string
    },
    closedAt: string,         // Generado por BD (timestamp)
    updatedAt: string         // Actualizado por BD
  }
}
```

**Response 400 Bad Request:**
```typescript
{
  success: false,
  error: {
    code: "INCIDENT_NOT_ASSIGNED",
    message: "Solo se pueden cerrar incidencias asignadas"
  }
}
```

**Datos Gestionados por:**
- **APP envía:** `closingNote`
- **BD actualiza:** `status` = 'closed', `closedAt` (timestamp), `updatedAt`
- **BD extrae:** `closedBy` del JWT

---

## 4.4. DASHBOARD

### 📊 GET `/dashboard/summary`

**Propósito:** Obtener resumen estadístico.

**Headers:**
```http
Authorization: Bearer {jwt_token}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    activeProjects: number,      // COUNT de BD (status='active')
    completedProjects: number,   // COUNT de BD (status='completed')
    openIncidents: number,       // COUNT de BD (status='open')
    assignedIncidents: number,   // COUNT de BD (status='assigned')
    closedIncidents: number,     // COUNT de BD (status='closed')
    totalUsers: number,          // COUNT de BD
    recentActivity: [            // JOIN + ORDER BY
      {
        type: "incident_created" | "project_created" | "incident_closed",
        description: string,
        projectName: string,
        userName: string,
        timestamp: string  // ISO 8601
      }
    ]
  }
}
```

**Datos Gestionados por:**
- **BD (COUNT):** Todos los contadores
- **BD (JOIN):** `recentActivity` (projects + incidents + users)
- **BD (ORDER BY):** `recentActivity` por timestamp DESC LIMIT 10

---

## 4.5. SINCRONIZACIÓN BATCH (AVANZADO)

### 🔄 POST `/sync/batch`

**Propósito:** Sincronizar múltiples items pendientes en una sola petición.

**Headers:**
```http
Authorization: Bearer {jwt_token}
Content-Type: application/json
```

**Request Body:**
```typescript
{
  projects: [
    {
      id: string,         // UUID cliente
      name: string,
      location: string,
      startDate: string,
      endDate: string,
      localCreatedAt: string  // Timestamp de Drift
    }
  ],
  incidents: [
    {
      id: string,
      projectId: string,
      description: string,
      author: string,
      reportedDate: string,
      localCreatedAt: string
    }
  ]
}
```

**Response 200 OK:**
```typescript
{
  success: true,
  data: {
    synced: {
      projects: string[],    // IDs sincronizados
      incidents: string[]
    },
    conflicts: [             // Items con conflictos
      {
        type: "project" | "incident",
        id: string,
        reason: "ALREADY_EXISTS" | "VERSION_MISMATCH",
        serverData: {...},
        clientData: {...}
      }
    ],
    failed: [                // Items que fallaron
      {
        type: "project" | "incident",
        id: string,
        error: string
      }
    ]
  }
}
```

**Datos Gestionados por:**
- **APP envía:** Arrays de items pendientes (de Drift)
- **BD procesa:** INSERT o UPDATE para cada item
- **Servidor detecta:** Conflictos (comparando timestamps)

---

## 5. MODELOS DE DATOS

### 📊 Esquema de Base de Datos (PostgreSQL)

```sql
-- Usuarios
CREATE TABLE users (
    id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
    name VARCHAR(255) NOT NULL,
    email VARCHAR(255) UNIQUE NOT NULL,
    password_hash VARCHAR(255) NOT NULL,
    role VARCHAR(50) NOT NULL CHECK (role IN ('admin', 'superintendent', 'resident', 'cabo')),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Proyectos
CREATE TABLE projects (
    id UUID PRIMARY KEY,  -- UUID del cliente, no auto-generado
    name VARCHAR(255) NOT NULL,
    location VARCHAR(255) NOT NULL,
    start_date TIMESTAMP NOT NULL,
    end_date TIMESTAMP NOT NULL,
    status VARCHAR(50) DEFAULT 'active' CHECK (status IN ('active', 'completed', 'cancelled')),
    description TEXT,
    budget DECIMAL(15, 2),
    created_by UUID REFERENCES users(id),
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Incidencias
CREATE TABLE incidents (
    id UUID PRIMARY KEY,  -- UUID del cliente
    project_id UUID NOT NULL REFERENCES projects(id) ON DELETE CASCADE,
    description TEXT NOT NULL,
    author VARCHAR(255) NOT NULL,
    reported_date TIMESTAMP NOT NULL,
    status VARCHAR(50) DEFAULT 'open' CHECK (status IN ('open', 'assigned', 'closed')),
    image_urls JSONB DEFAULT '[]',  -- Array de strings
    assigned_to_id UUID REFERENCES users(id),
    closing_note TEXT,
    closed_at TIMESTAMP,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    updated_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

-- Índices para performance
CREATE INDEX idx_projects_status ON projects(status);
CREATE INDEX idx_projects_created_by ON projects(created_by);
CREATE INDEX idx_incidents_project_id ON incidents(project_id);
CREATE INDEX idx_incidents_status ON incidents(status);
CREATE INDEX idx_incidents_assigned_to ON incidents(assigned_to_id);

-- Trigger para updated_at automático
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
    NEW.updated_at = CURRENT_TIMESTAMP;
    RETURN NEW;
END;
$$ language 'plpgsql';

CREATE TRIGGER update_projects_updated_at BEFORE UPDATE ON projects
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_incidents_updated_at BEFORE UPDATE ON incidents
FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();
```

---

## 6. GESTIÓN DE UUIDS Y TIMESTAMPS

### 🆔 Generación de UUIDs

**Estrategia:** Cliente genera UUIDs para permitir offline-first.

```dart
// En la app (Flutter)
import 'package:uuid/uuid.dart';

final uuid = Uuid();
final projectId = uuid.v4();  // Ejemplo: "550e8400-e29b-41d4-a716-446655440000"
```

**En el Servidor:**

- **Aceptar UUID del cliente** en POST requests
- **Verificar unicidad** antes de insertar
- **Si existe:** Retornar 409 Conflict con datos existentes
- **Si no existe:** Usar el UUID proporcionado

```javascript
// Ejemplo en Node.js
app.post('/projects', async (req, res) => {
  const { id, name, location, startDate, endDate } = req.body;
  
  // Verificar si ya existe
  const existing = await db.projects.findOne({ id });
  if (existing) {
    return res.status(409).json({
      success: false,
      error: {
        code: 'PROJECT_ALREADY_EXISTS',
        message: 'Ya existe un proyecto con ese ID',
        details: { existingProject: existing }
      }
    });
  }
  
  // Insertar con UUID del cliente
  const project = await db.projects.create({
    id,  // UUID del cliente
    name,
    location,
    startDate,
    endDate,
    createdBy: req.user.id,  // Del JWT
    status: 'active'
  });
  
  res.status(201).json({ success: true, data: project });
});
```

### 📅 Manejo de Timestamps

**Formato:** ISO 8601 UTC

```
2025-10-12T15:30:00.000Z
```

**En la App (Dart):**

```dart
// Serialización
final isoString = DateTime.now().toUtc().toIso8601String();

// Deserialización
final dateTime = DateTime.parse('2025-10-12T15:30:00.000Z');
```

**En el Servidor:**

- **Generados por BD:** `createdAt`, `updatedAt` (TIMESTAMP DEFAULT CURRENT_TIMESTAMP)
- **Enviados por cliente:** `startDate`, `endDate`, `reportedDate`
- **Retornados al cliente:** Todos en formato ISO 8601

**Drift (SQLite):**

```dart
// Drift convierte automáticamente DateTime ↔ INTEGER (Unix timestamp)
DateTimeColumn get createdAt => dateTime()();

// Al leer:
final project = await db.select(db.projects).getSingle();
final createdAt = project.createdAt;  // DateTime nativo

// Al escribir:
await db.into(db.projects).insert(
  ProjectsCompanion.insert(
    createdAt: Value(DateTime.now()),
  ),
);
```

---

## 7. MANEJO DE ERRORES

### 🚨 Códigos de Error Estándar

| Código HTTP | Error Code | Descripción |
|-------------|------------|-------------|
| 400 | `VALIDATION_ERROR` | Datos inválidos en request |
| 401 | `INVALID_CREDENTIALS` | Login falló |
| 401 | `UNAUTHORIZED` | Token inválido/expirado |
| 403 | `FORBIDDEN` | Sin permisos para la acción |
| 404 | `NOT_FOUND` | Recurso no existe |
| 409 | `CONFLICT` | UUID duplicado, estado inválido |
| 422 | `UNPROCESSABLE_ENTITY` | Lógica de negocio falló |
| 429 | `RATE_LIMIT_EXCEEDED` | Demasiadas peticiones |
| 500 | `INTERNAL_SERVER_ERROR` | Error del servidor |
| 503 | `SERVICE_UNAVAILABLE` | Mantenimiento |

### 📝 Estructura de Error

```typescript
{
  success: false,
  error: {
    code: string,          // Código de error (ver tabla)
    message: string,       // Mensaje legible
    details?: object,      // Información adicional (opcional)
    timestamp: string      // ISO 8601
  }
}
```

### 🔧 Manejo en la App

```dart
try {
  final response = await apiClient.post('/projects', body: project);
  // Éxito
} on DioException catch (e) {
  if (e.response?.statusCode == 409) {
    // UUID duplicado - es probable que ya se haya sincronizado
    await localDataSource.markAsSynced(project.id);
  } else if (e.response?.statusCode == 401) {
    // Token expirado - renovar
    await authRepository.refreshToken();
  } else {
    // Otros errores - mantener como pendiente
    AppLogger.error('Error al sincronizar: ${e.message}');
  }
}
```

---

## 8. CONSIDERACIONES DE SEGURIDAD

### 🔐 Autenticación JWT

**Token de Acceso:**
- Expiración: 1 hora
- Almacenamiento: Memoria (Provider)
- Payload: `{ userId, role, exp }`

**Token de Renovación:**
- Expiración: 30 días
- Almacenamiento: Secure Storage
- Solo para endpoint `/auth/refresh`

### 🛡️ Autorización por Rol

| Rol | Permisos |
|-----|----------|
| **admin** | Todo (CRUD proyectos, incidents, usuarios) |
| **superintendent** | CRUD proyectos, CRUD incidents, Asignar incidents |
| **resident** | Read proyectos, CRUD incidents, Asignar incidents |
| **cabo** | Read proyectos, Read incidents |

**Implementación en Servidor:**

```javascript
// Middleware de autorización
function authorize(roles) {
  return (req, res, next) => {
    if (!roles.includes(req.user.role)) {
      return res.status(403).json({
        success: false,
        error: {
          code: 'FORBIDDEN',
          message: 'No tienes permisos para esta acción'
        }
      });
    }
    next();
  };
}

// Uso
app.delete('/projects/:id', 
  authenticate,  // Verificar JWT
  authorize(['admin']),  // Solo admins
  deleteProject
);
```

### 🔒 Rate Limiting

```
- 100 requests/minuto por usuario
- 10 login attempts/15 minutos por IP
- Respuesta 429 con header Retry-After
```

### 🌐 CORS

```javascript
// Express
app.use(cors({
  origin: [
    'https://strop.app',
    'http://localhost:*'  // Solo en desarrollo
  ],
  methods: ['GET', 'POST', 'PUT', 'PATCH', 'DELETE'],
  allowedHeaders: ['Authorization', 'Content-Type']
}));
```

---

## 9. PLAN DE IMPLEMENTACIÓN

### 📋 Fase 1: MVP (Esencial)

**Backend:**
1. ✅ Setup: Node.js + Express + PostgreSQL
2. ✅ Auth: JWT + bcrypt
3. ✅ Endpoints:
   - POST `/auth/login`
   - GET `/auth/me`
   - GET `/projects`
   - POST `/projects`
   - GET `/projects/{id}/incidents`
   - POST `/projects/{id}/incidents`

**App:**
1. ✅ Crear `ProjectRemoteDataSource` real (sustituir Mock)
2. ✅ Crear `IncidentRemoteDataSource` real
3. ✅ Configurar Dio con interceptores JWT
4. ✅ Probar flujo offline-first completo

**Tiempo estimado:** 2-3 días

---

### 📋 Fase 2: Features Completas

**Backend:**
1. ✅ PATCH `/incidents/{id}/assign`
2. ✅ PATCH `/incidents/{id}/close`
3. ✅ GET `/dashboard/summary`
4. ✅ POST `/auth/logout`
5. ✅ POST `/auth/refresh`

**App:**
1. ✅ Implementar auto-refresh de token
2. ✅ Mejorar manejo de errores (códigos específicos)
3. ✅ Agregar logs de sincronización

**Tiempo estimado:** 2 días

---

### 📋 Fase 3: Optimizaciones

**Backend:**
1. ✅ POST `/sync/batch` (sincronización masiva)
2. ✅ Índices de BD optimizados
3. ✅ Caché con Redis (opcional)
4. ✅ Rate limiting

**App:**
1. ✅ Sincronización en background (WorkManager/BackgroundFetch)
2. ✅ Retry automático con backoff exponencial
3. ✅ Notificaciones de sincronización

**Tiempo estimado:** 3-4 días

---

### 📋 Fase 4: Avanzado (Futuro)

1. ✅ Upload de imágenes (S3 o similar)
2. ✅ WebSockets para updates en tiempo real
3. ✅ GraphQL (alternativa a REST)
4. ✅ Paginación con cursor (más eficiente)

---

## 📊 RESUMEN: RESPONSABILIDADES DE DATOS

| Campo/Dato | Generado por | Enviado por | Almacenado en |
|------------|--------------|-------------|---------------|
| **UUIDs (id)** | APP (cliente) | APP → API | API BD + Drift |
| **Datos de negocio** | Usuario (input) | APP → API | API BD + Drift |
| **createdAt/updatedAt** | BD (CURRENT_TIMESTAMP) | API → APP | API BD + Drift |
| **JWT tokens** | Servidor (auth) | API → APP | APP (memoria/secure storage) |
| **pendingSync** | Drift (bool) | - | Solo Drift |
| **syncedAt** | Drift (al sincronizar) | - | Solo Drift |
| **Contadores (dashboard)** | BD (COUNT queries) | API → APP | APP (memoria temporal) |

---

## 🎯 CRITERIOS DE ÉXITO

### ✅ La API está completa cuando:

1. ✅ Todos los endpoints definidos responden correctamente
2. ✅ Acepta UUIDs del cliente en POST requests
3. ✅ Retorna timestamps en formato ISO 8601
4. ✅ Maneja errores con códigos estándar
5. ✅ Implementa autenticación JWT
6. ✅ Persistencia en BD real (no in-memory)
7. ✅ Respeta estructura de respuesta definida

### ✅ La integración App-API está completa cuando:

1. ✅ Mock datasources eliminados completamente
2. ✅ Offline-first funciona (guarda local primero)
3. ✅ Merge inteligente protege datos pendientes
4. ✅ Sincronización automática al reconectar
5. ✅ Manejo de errores 409 (UUID duplicado)
6. ✅ UI muestra badges de sincronización
7. ✅ Proyectos NO desaparecen al reiniciar app

---

## 📞 PRÓXIMOS PASOS

1. **Compartir este documento** con el equipo de backend
2. **Configurar entorno** de desarrollo (PostgreSQL, Node.js)
3. **Implementar endpoints** siguiendo el orden de fases
4. **Probar con Postman** cada endpoint antes de integrar
5. **Actualizar app Flutter** para usar API real
6. **Testing end-to-end** de flujo offline-first
7. **Deploy a staging** para pruebas beta
8. **Monitoreo y logs** en producción

---

## 📚 REFERENCIAS

- **Clean Architecture:** [Blog de Uncle Bob](https://blog.cleancoder.com/)
- **Drift ORM:** [drift.simonbinder.eu](https://drift.simonbinder.eu/)
- **JWT Best Practices:** [jwt.io](https://jwt.io/)
- **RESTful API Design:** [REST API Tutorial](https://restfulapi.net/)
- **UUID RFC:** [RFC 4122](https://www.rfc-editor.org/rfc/rfc4122)
- **ISO 8601:** [Wikipedia](https://en.wikipedia.org/wiki/ISO_8601)

---

> **📝 NOTA FINAL:** Esta especificación está diseñada para ser implementada por cualquier stack backend (Node.js, Python/Django, PHP/Laravel, .NET, Go, etc.). Los contratos de API son agnósticos de tecnología.

---

**Versión:** 1.0  
**Fecha:** 12 de octubre de 2025  
**Autor:** Análisis completo de código Strop App  
**Estado:** Listo para implementación
