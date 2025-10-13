import 'package:flutter/foundation.dart';

import '../../data/datasources/local/incident_local_datasource.dart';
import '../../data/datasources/local/project_local_datasource.dart';
import '../../data/datasources/remote/incident_remote_datasource.dart';
import '../../data/datasources/remote/project_remote_datasource.dart';
import '../sync/sync_service.dart';
import '../utils/network_info.dart';
import 'package:get_it/get_it.dart';

final sl = GetIt.instance;

/// Registra el servicio de sincronización para modo offline.
void setupSyncDependencies() {
  // SyncService (solo para plataformas no-web)
  if (!kIsWeb) {
    sl.registerLazySingleton<SyncService>(
      () => SyncService(
        networkInfo: sl<NetworkInfo>(),
        projectLocalDataSource: sl<ProjectLocalDataSource>(),
        projectRemoteDataSource: sl<ProjectRemoteDataSource>(),
        incidentLocalDataSource: sl<IncidentLocalDataSource>(),
        incidentRemoteDataSource: sl<IncidentRemoteDataSource>(),
      ),
    );
  }
}