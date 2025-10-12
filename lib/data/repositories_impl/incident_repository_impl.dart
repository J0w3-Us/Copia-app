import 'package:flutter/foundation.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/network_info.dart';
import '../../domain/entities/incident_entity.dart';
import '../../domain/entities/user_entity.dart';
import '../../domain/repositories/incident_repository.dart';
import '../datasources/local/incident_local_datasource.dart';
import '../datasources/remote/incident_remote_datasource.dart';
import '../models/incident_model.dart';
import '../models/user_model.dart';

class IncidentRepositoryImpl implements IncidentRepository {
  final IncidentRemoteDataSource remoteDataSource;
  final IncidentLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  IncidentRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<List<Incident>> getIncidentsForProject(String projectId) async {
    AppLogger.repository('═══ getIncidentsForProject($projectId) iniciado ═══');

    // Para Web, solo datos remotos (sin persistencia local)
    if (kIsWeb) {
      AppLogger.repository('Plataforma Web detectada. Obteniendo solo datos remotos...');
      try {
        final incidents = await remoteDataSource.getIncidentsForProject(projectId);
        AppLogger.repository('✓ ${incidents.length} incidencias obtenidas desde remoto (Web)');
        return incidents;
      } catch (e) {
        AppLogger.repository('Error al obtener incidencias remotas en Web: $e', isError: true);
        rethrow;
      }
    }

    // Estrategia Offline-First para plataformas móviles/desktop
    final isOnline = await networkInfo.checkConnection();
    AppLogger.repository('Estado de conexión: ${isOnline ? "ONLINE" : "OFFLINE"}');

    if (isOnline) {
      AppLogger.repository('Modo ONLINE: Intentando sincronizar con servidor...');
      try {
        // Obtener datos del servidor
        final remoteIncidents = await remoteDataSource.getIncidentsForProject(projectId);
        AppLogger.repository('✓ ${remoteIncidents.length} incidencias obtenidas desde servidor');

        // Actualizar caché local
        await localDataSource.cacheIncidents(remoteIncidents, fromRemote: true);
        AppLogger.repository('✓ Caché local actualizada');

        // Retornar datos locales (ahora incluyen los remotos)
        final finalIncidents = await localDataSource.getIncidentsForProject(projectId);
        AppLogger.repository('✓ ${finalIncidents.length} incidencias totales (incluye pending)');

        return finalIncidents;
      } catch (e) {
        AppLogger.repository(
          'Error al obtener datos remotos. Recurriendo a caché local...',
          isError: true,
        );
        AppLogger.error('', error: e, category: AppLogger.categoryRepository);

        // Fallback a caché local si falla el servidor
        final cachedIncidents = await localDataSource.getIncidentsForProject(projectId);
        AppLogger.repository('✓ ${cachedIncidents.length} incidencias obtenidas desde caché');
        return cachedIncidents;
      }
    } else {
      AppLogger.repository('Modo OFFLINE: Obteniendo datos desde caché local...');
      final cachedIncidents = await localDataSource.getIncidentsForProject(projectId);
      AppLogger.repository('✓ ${cachedIncidents.length} incidencias obtenidas desde caché');
      return cachedIncidents;
    }
  }

  @override
  Future<void> createIncident(Incident incident) async {
    AppLogger.repository('═══ createIncident() iniciado ═══');
    AppLogger.repository('Incidencia: ${incident.description}');

    // PASO 1: SIEMPRE guardar en local primero (Offline-First)
    try {
      await localDataSource.saveIncident(incident, pendingSync: true);
      AppLogger.repository('✓ Incidencia guardada localmente (pendingSync: true)');
    } catch (e) {
      AppLogger.repository('Error crítico al guardar en local: $e', isError: true);
      throw Exception('No se pudo guardar la incidencia localmente: $e');
    }

    // PASO 2: Intentar sincronizar con el servidor si hay conexión
    final isOnline = await networkInfo.checkConnection();

    if (isOnline) {
      AppLogger.repository('Conexión disponible. Intentando sincronizar con servidor...');
      try {
        final incidentModel = IncidentModel(
          id: incident.id,
          projectId: incident.projectId,
          description: incident.description,
          author: incident.author,
          reportedDate: incident.reportedDate,
          status: incident.status,
          imageUrls: incident.imageUrls,
          assignedTo: incident.assignedTo ?? '',
          assignedToId: incident.assignedToId ?? '',
          closingNote: incident.closingNote ?? '',
        );

        await remoteDataSource.createIncident(incident.projectId, incidentModel);
        AppLogger.repository('✓ Incidencia sincronizada con servidor');

        // Marcar como sincronizado en local
        await localDataSource.markAsSynced(incident.id);
        AppLogger.repository('✓ Incidencia marcada como sincronizada localmente');
      } catch (e) {
        AppLogger.repository(
          'Error al sincronizar con servidor. Quedará pendiente para sync posterior.',
          isError: true,
        );
        AppLogger.error('', error: e, category: AppLogger.categoryRepository);
        // No lanzamos el error, el usuario ya tiene su incidencia guardada localmente
      }
    } else {
      AppLogger.repository('Sin conexión. Incidencia quedará pendiente de sincronización.');
    }
  }

  @override
  Future<Incident> getIncidentById(String incidentId) async {
    AppLogger.repository('═══ getIncidentById($incidentId) iniciado ═══');

    // Para Web, solo datos remotos
    if (kIsWeb) {
      try {
        final incident = await remoteDataSource.getIncidentById(incidentId);
        AppLogger.repository('✓ Incidencia obtenida desde remoto (Web)');
        return incident;
      } catch (e) {
        AppLogger.repository('Error al obtener incidencia remota en Web: $e', isError: true);
        rethrow;
      }
    }

    // Estrategia Offline-First
    final isOnline = await networkInfo.checkConnection();

    if (isOnline) {
      try {
        // Intentar obtener del servidor primero
        final remoteIncident = await remoteDataSource.getIncidentById(incidentId);
        AppLogger.repository('✓ Incidencia obtenida desde servidor');

        // Actualizar caché local
        await localDataSource.updateIncident(remoteIncident, pendingSync: false);

        return remoteIncident;
      } catch (e) {
        AppLogger.repository('Error al obtener desde servidor, buscando en local...', isError: true);

        // Fallback a local
        final localIncident = await localDataSource.getIncidentById(incidentId);
        if (localIncident != null) {
          AppLogger.repository('✓ Incidencia obtenida desde caché local');
          return localIncident;
        }

        throw Exception('Incidencia no encontrada');
      }
    } else {
      // Offline: buscar en local
      final localIncident = await localDataSource.getIncidentById(incidentId);
      if (localIncident != null) {
        AppLogger.repository('✓ Incidencia obtenida desde caché local (OFFLINE)');
        return localIncident;
      }

      throw Exception('Incidencia no encontrada (sin conexión)');
    }
  }

  @override
  Future<Incident> assignIncident(String incidentId, User user) async {
    AppLogger.repository('═══ assignIncident($incidentId) iniciado ═══');

    final userModel = UserModel(
      id: user.id,
      name: user.name,
      email: user.email,
      role: user.role,
    );

    // Para Web, solo API
    if (kIsWeb) {
      try {
        final incident = await remoteDataSource.assignIncident(incidentId, userModel);
        AppLogger.repository('✓ Incidencia asignada exitosamente (Web)');
        return incident;
      } catch (e) {
        AppLogger.repository('Error al asignar incidencia en Web: $e', isError: true);
        rethrow;
      }
    }

    // Offline-First: Guardar cambio localmente primero
    final localIncident = await localDataSource.getIncidentById(incidentId);
    if (localIncident != null) {
      final updatedIncident = IncidentModel(
        id: localIncident.id,
        projectId: localIncident.projectId,
        description: localIncident.description,
        author: localIncident.author,
        reportedDate: localIncident.reportedDate,
        status: IncidentStatus.assigned,
        imageUrls: localIncident.imageUrls,
        assignedTo: user.name,
        assignedToId: user.id,
        closingNote: localIncident.closingNote ?? '',
      );

      await localDataSource.updateIncident(updatedIncident, pendingSync: true);
      AppLogger.repository('✓ Incidencia actualizada localmente');

      // Intentar sincronizar si hay conexión
      final isOnline = await networkInfo.checkConnection();
      if (isOnline) {
        try {
          final remoteIncident = await remoteDataSource.assignIncident(incidentId, userModel);
          await localDataSource.markAsSynced(incidentId);
          AppLogger.repository('✓ Asignación sincronizada con servidor');
          return remoteIncident;
        } catch (e) {
          AppLogger.repository('Error al sincronizar asignación. Quedará pendiente.', isError: true);
          return updatedIncident;
        }
      }

      return updatedIncident;
    }

    throw Exception('Incidencia no encontrada localmente');
  }

  @override
  Future<Incident> closeIncident(String incidentId, String closingNote) async {
    AppLogger.repository('═══ closeIncident($incidentId) iniciado ═══');

    // Para Web, solo API
    if (kIsWeb) {
      try {
        final incident = await remoteDataSource.closeIncident(incidentId, closingNote);
        AppLogger.repository('✓ Incidencia cerrada exitosamente (Web)');
        return incident;
      } catch (e) {
        AppLogger.repository('Error al cerrar incidencia en Web: $e', isError: true);
        rethrow;
      }
    }

    // Offline-First: Guardar cambio localmente primero
    final localIncident = await localDataSource.getIncidentById(incidentId);
    if (localIncident != null) {
      final closedIncident = IncidentModel(
        id: localIncident.id,
        projectId: localIncident.projectId,
        description: localIncident.description,
        author: localIncident.author,
        reportedDate: localIncident.reportedDate,
        status: IncidentStatus.closed,
        imageUrls: localIncident.imageUrls,
        assignedTo: localIncident.assignedTo ?? '',
        assignedToId: localIncident.assignedToId ?? '',
        closingNote: closingNote,
      );

      await localDataSource.updateIncident(closedIncident, pendingSync: true);
      AppLogger.repository('✓ Incidencia cerrada localmente');

      // Intentar sincronizar si hay conexión
      final isOnline = await networkInfo.checkConnection();
      if (isOnline) {
        try {
          final remoteIncident = await remoteDataSource.closeIncident(incidentId, closingNote);
          await localDataSource.markAsSynced(incidentId);
          AppLogger.repository('✓ Cierre sincronizado con servidor');
          return remoteIncident;
        } catch (e) {
          AppLogger.repository('Error al sincronizar cierre. Quedará pendiente.', isError: true);
          return closedIncident;
        }
      }

      return closedIncident;
    }

    throw Exception('Incidencia no encontrada localmente');
  }
}
