import 'package:flutter/foundation.dart';
import '../../core/utils/app_logger.dart';
import '../../core/utils/network_info.dart';
import '../../domain/entities/project_entity.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/local/project_local_datasource.dart';
import '../datasources/remote/project_remote_datasource.dart';
import '../models/project_model.dart';

class ProjectRepositoryImpl implements ProjectRepository {
  final ProjectRemoteDataSource remoteDataSource;
  final ProjectLocalDataSource localDataSource;
  final NetworkInfo networkInfo;

  ProjectRepositoryImpl({
    required this.remoteDataSource,
    required this.localDataSource,
    required this.networkInfo,
  });

  @override
  Future<List<Project>> getProjects() async {
    AppLogger.repository('═══ getProjects() iniciado ═══');
    
    // Para Web, solo datos remotos (sin persistencia local)
    if (kIsWeb) {
      AppLogger.repository('Plataforma Web detectada. Obteniendo solo datos remotos...');
      try {
        final projects = await remoteDataSource.getProjects();
        AppLogger.repository('✓ ${projects.length} proyectos obtenidos desde remoto (Web)');
        return projects;
      } catch (e) {
        AppLogger.repository('Error al obtener proyectos remotos en Web: $e', isError: true);
        rethrow;
      }
    }

    // Estrategia Offline-First para plataformas móviles/desktop
    final isOnline = await networkInfo.checkConnection();
    AppLogger.repository('Estado de conexión: ${isOnline ? "ONLINE" : "OFFLINE"}');

    if (isOnline) {
      AppLogger.repository('Modo ONLINE: Intentando sincronizar con servidor...');
      try {
        // Verificar proyectos locales antes de sincronizar
        final localProjects = await localDataSource.getProjects();
        final pendingProjects = await localDataSource.getPendingProjects();
        AppLogger.repository('Estado local antes de sincronizar:');
        AppLogger.repository('  - Total proyectos locales: ${localProjects.length}');
        AppLogger.repository('  - Proyectos pendientes: ${pendingProjects.length}');
        
        // Obtener datos del servidor
        final remoteProjects = await remoteDataSource.getProjects();
        AppLogger.repository('✓ ${remoteProjects.length} proyectos obtenidos desde servidor');

        // Actualizar caché local con merge inteligente
        await localDataSource.cacheProjects(remoteProjects, fromRemote: true);
        AppLogger.repository('✓ Caché local actualizada con merge inteligente');

        // Verificar resultado del merge
        final finalLocalProjects = await localDataSource.getProjects();
        AppLogger.repository('Estado local después del merge:');
        AppLogger.repository('  - Total proyectos: ${finalLocalProjects.length}');
        
        return finalLocalProjects;
      } catch (e) {
        AppLogger.repository(
          'Error al obtener datos remotos. Recurriendo a caché local...', 
          isError: true
        );
        AppLogger.error('', error: e, category: AppLogger.categoryRepository);

        // Fallback a caché local si falla el servidor
        final cachedProjects = await localDataSource.getProjects();
        AppLogger.repository('✓ ${cachedProjects.length} proyectos obtenidos desde caché');
        return cachedProjects;
      }
    } else {
      AppLogger.repository('Modo OFFLINE: Obteniendo datos desde caché local...');
      final cachedProjects = await localDataSource.getProjects();
      AppLogger.repository('✓ ${cachedProjects.length} proyectos obtenidos desde caché');
      return cachedProjects;
    }
  }

  @override
  Future<void> createProject(Project project) async {
    AppLogger.repository('═══ createProject() iniciado ═══');
    AppLogger.repository('Proyecto: ${project.name}');

    // PASO 1: SIEMPRE guardar en local primero (Offline-First)
    try {
      await localDataSource.saveProject(project, pendingSync: true);
      AppLogger.repository('✓ Proyecto guardado localmente (pendingSync: true)');
    } catch (e) {
      AppLogger.repository('Error crítico al guardar en local: $e', isError: true);
      throw Exception('No se pudo guardar el proyecto localmente: $e');
    }

    // PASO 2: Intentar sincronizar con el servidor si hay conexión
    final isOnline = await networkInfo.checkConnection();
    
    if (isOnline) {
      AppLogger.repository('Conexión disponible. Intentando sincronizar con servidor...');
      try {
        final projectModel = ProjectModel(
          id: project.id,
          name: project.name,
          location: project.location,
          startDate: project.startDate,
          endDate: project.endDate,
        );

        await remoteDataSource.createProject(projectModel);
        AppLogger.repository('✓ Proyecto sincronizado con servidor');

        // Marcar como sincronizado en local
        await localDataSource.markAsSynced(project.id);
        AppLogger.repository('✓ Proyecto marcado como sincronizado localmente');
      } catch (e) {
        // Si la API falla estando online, el proyecto queda pendiente
        // NO lanzamos la excepción porque el guardado local fue exitoso
        AppLogger.repository(
          '⚠️ API falló. Proyecto guardado localmente, sincronización pendiente.',
          isError: false,
        );
        AppLogger.warning('Error de sincronización: $e', 
            category: AppLogger.categoryRepository);
        
        // IMPORTANTE: No lanzar excepción aquí.
        // El proyecto está guardado localmente y se sincronizará después.
      }
    } else {
      AppLogger.repository('Sin conexión. Proyecto quedará pendiente de sincronización.');
    }

    AppLogger.repository('═══ createProject() completado ═══');
  }
}
