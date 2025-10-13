import 'package:flutter/foundation.dart';
import '../entities/project_entity.dart';
import '../repositories/project_repository.dart';
import '../../core/utils/app_logger.dart';

class SyncProjectsUseCase {
  final ProjectRepository repository;

  SyncProjectsUseCase(this.repository);

  Future<List<Project>> call() async {
    AppLogger.info('═══ SyncProjectsUseCase iniciado ═══', category: AppLogger.categoryRepository);

    // Web y Desktop: solo API remota (no hay persistencia local)
    if (kIsWeb) {
      AppLogger.info('Plataforma Web detectada. Solo API remota.', category: AppLogger.categoryRepository);
      try {
        final remoteProjects = await repository.getRemoteProjects();
        AppLogger.info('✓ ${remoteProjects.length} proyectos obtenidos', category: AppLogger.categoryRepository);
        return remoteProjects;
      } catch (e) {
        AppLogger.error('Error al obtener proyectos remotos en Web', error: e, category: AppLogger.categoryRepository);
        rethrow;
      }
    }

    // Móvil: Estrategia Offline-First con Drift
    final isOnline = await repository.isOnline();
    AppLogger.info('Móvil - Estado de conexión: ${isOnline ? "ONLINE" : "OFFLINE"}', category: AppLogger.categoryRepository);

    if (isOnline) {
      try {
        AppLogger.info('Obteniendo proyectos del servidor...', category: AppLogger.categoryRepository);
        final remoteProjects = await repository.getRemoteProjects();
        AppLogger.info('✓ ${remoteProjects.length} proyectos obtenidos', category: AppLogger.categoryRepository);

        await repository.saveProjectsLocally(remoteProjects);
        AppLogger.info('✓ Caché local actualizada', category: AppLogger.categoryRepository);

        return await repository.getLocalProjects();
      } catch (e) {
        AppLogger.warning('Error al sincronizar. Usando caché local...', category: AppLogger.categoryRepository);
        return await repository.getLocalProjects();
      }
    } else {
      AppLogger.info('Modo OFFLINE: obteniendo desde caché local...', category: AppLogger.categoryRepository);
      return await repository.getLocalProjects();
    }
  }
}
