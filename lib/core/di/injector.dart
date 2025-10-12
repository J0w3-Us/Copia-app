import 'package:flutter/foundation.dart';
import 'package:get_it/get_it.dart';
import 'package:connectivity_plus/connectivity_plus.dart';

// Core
import '../../data/datasources/local/app_database.dart';
import '../api/api_client.dart';
import '../storage/token_storage.dart';
import '../storage/secure_storage_interface.dart';
import '../storage/secure_storage_factory.dart';
import '../utils/network_info.dart';
import '../sync/sync_service.dart';

// Data
import '../../data/datasources/local/project_local_datasource.dart';
import '../../data/datasources/local/project_local_datasource_impl.dart';
import '../../data/datasources/local/incident_local_datasource.dart';
import '../../data/datasources/local/incident_local_datasource_impl.dart';
import '../../data/datasources/remote/auth_remote_datasource.dart';
import '../../data/datasources/remote/project_remote_datasource.dart';
import '../../data/datasources/remote/dashboard_remote_datasource.dart';
import '../../data/datasources/remote/incident_remote_datasource.dart';
import '../../data/repositories_impl/auth_repository_impl.dart';
import '../../data/repositories_impl/dashboard_repository_impl.dart';
import '../../data/repositories_impl/incident_repository_impl.dart';
import '../../data/repositories_impl/project_repository_impl.dart';

// Domain
import '../../domain/entities/project_entity.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/repositories/project_repository.dart';
import '../../data/models/pending_project_data.dart';
import '../../domain/usecases/assign_incident.dart';
import '../../domain/usecases/close_incident.dart';
import '../../domain/usecases/create_incident.dart';
import '../../domain/usecases/create_project.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/get_dashboard_summary.dart';
import '../../domain/usecases/get_incident_by_id.dart';
import '../../domain/usecases/get_incidents_for_project.dart';
import '../../domain/usecases/get_projects.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/logout.dart';

// Features
import '../../features/auth/presentation/providers/auth_provider.dart';
import '../../features/dashboard/presentation/providers/dashboard_provider.dart';
import '../../features/incidents/presentation/providers/incident_provider.dart';
import '../../features/projects/presentation/providers/project_provider.dart';

// Tu instancia de GetIt, respetando tu nomenclatura
final GetIt sl = GetIt.instance;

// CAMBIO: La función ahora es async para esperar la creación de la DB
Future<void> setupDependencies() async {
  // =================== CORE ===================
  
  // Connectivity
  sl.registerLazySingleton(() => Connectivity());
  
  // Network Info (nuevo servicio mejorado)
  sl.registerLazySingleton<NetworkInfo>(
    () => NetworkInfo(sl<Connectivity>()),
  );
  
  // Secure Storage (multiplataforma: Web usa localStorage, Móvil usa Keychain/Keystore)
  sl.registerLazySingleton<SecureStorageInterface>(() => createSecureStorage());
  
  // Token Storage (usa la implementación multiplataforma)
  sl.registerLazySingleton<TokenStorage>(
    () => TokenStorage(sl<SecureStorageInterface>()),
  );
  
  // API Client
  sl.registerLazySingleton<ApiClient>(
    () => ApiClient(sl<TokenStorage>()),
  );
  
  // Base de datos (solo para plataformas no-web)
  if (!kIsWeb) {
    final db = await AppDatabase.create();
    sl.registerSingleton<AppDatabase>(db);
  }

  // =================== DATOS ===================
  // Fuentes de Datos (DataSource)
  
  // Auth DataSource (real)
  sl.registerLazySingleton<AuthDataSource>(
    () => AuthRemoteDataSource(sl<ApiClient>(), sl<TokenStorage>()),
  );
  
  // Project DataSource (real)
  sl.registerLazySingleton<ProjectRemoteDataSource>(
    () => ProjectRemoteDataSourceImpl(sl<ApiClient>()),
  );

  // Local DataSource (solo para plataformas no-web)
  if (!kIsWeb) {
    sl.registerLazySingleton<ProjectLocalDataSource>(
      () => ProjectLocalDataSourceImpl(sl<AppDatabase>()),
    );
  } else {
    // Si es web, registramos una implementación "falsa" que no hace nada.
    sl.registerLazySingleton<ProjectLocalDataSource>(() => FakeLocalDataSource());
  }

  // Dashboard DataSource (real API)
  sl.registerLazySingleton<DashboardDataSource>(
    () => DashboardRemoteDataSourceImpl(sl<ApiClient>()),
  );
  
  // Incident DataSource (real API)
  sl.registerLazySingleton<IncidentRemoteDataSource>(
    () => IncidentRemoteDataSourceImpl(sl<ApiClient>()),
  );

  // Incident Local DataSource (solo para plataformas no-web)
  if (!kIsWeb) {
    sl.registerLazySingleton<IncidentLocalDataSource>(
      () => IncidentLocalDataSourceImpl(sl<AppDatabase>()),
    );
  } else {
    // Si es web, registramos una implementación "falsa" que no hace nada.
    sl.registerLazySingleton<IncidentLocalDataSource>(() => FakeIncidentLocalDataSource());
  }

  // Repositorios
  sl.registerLazySingleton<ProjectRepository>(
    () => ProjectRepositoryImpl(
      remoteDataSource: sl<ProjectRemoteDataSource>(),
      localDataSource: sl<ProjectLocalDataSource>(),
      networkInfo: sl<NetworkInfo>(), // Usando el nuevo servicio
    ),
  );
  sl.registerLazySingleton<IncidentRepository>(
    () => IncidentRepositoryImpl(
      remoteDataSource: sl<IncidentRemoteDataSource>(),
      localDataSource: sl<IncidentLocalDataSource>(),
      networkInfo: sl<NetworkInfo>(),
    ),
  );
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl<DashboardDataSource>()),
  );
  sl.registerLazySingleton<AuthRepository>(
    () => AuthRepositoryImpl(sl<AuthDataSource>()),
  );

  // =================== SERVICIOS DE SINCRONIZACIÓN ===================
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

  // =================== DOMINIO ===================
  // Casos de Uso (UseCases)
  sl.registerFactory(() => GetProjects(sl<ProjectRepository>()));
  sl.registerFactory(() => CreateProject(sl<ProjectRepository>()));
  sl.registerFactory(() => GetIncidentsForProject(sl<IncidentRepository>()));
  sl.registerFactory(() => CreateIncident(sl<IncidentRepository>()));
  sl.registerFactory(() => GetIncidentById(sl<IncidentRepository>()));
  sl.registerFactory(() => AssignIncident(sl<IncidentRepository>()));
  sl.registerFactory(() => CloseIncident(sl<IncidentRepository>()));
  sl.registerFactory(() => GetDashboardSummary(sl<DashboardRepository>()));
  sl.registerFactory(() => Login(sl<AuthRepository>()));
  sl.registerFactory(() => Logout(sl<AuthRepository>()));
  sl.registerFactory(() => GetCurrentUser(sl<AuthRepository>()));

  // =================== PRESENTACIÓN ===================
  // Providers
  sl.registerFactory(
    () => ProjectProvider(
      sl<GetProjects>(),
      sl<CreateProject>(),
      syncService: kIsWeb ? null : sl<SyncService>(),
    ),
  );
  sl.registerFactory(
    () => IncidentProvider(
      sl<GetIncidentsForProject>(),
      sl<CreateIncident>(),
      sl<GetIncidentById>(),
      sl<AssignIncident>(),
      sl<CloseIncident>(),
      syncService: kIsWeb ? null : sl<SyncService>(),
    ),
  );
  sl.registerFactory(() => DashboardProvider(sl<GetDashboardSummary>()));
  sl.registerLazySingleton(() => AuthProvider(sl<Login>(), sl<Logout>(), sl<GetCurrentUser>()));
}

// Clase de ayuda para plataformas no móviles (Web)
class FakeLocalDataSource implements ProjectLocalDataSource {
  @override
  Future<void> cacheProjects(List<Project> projects, {bool fromRemote = false}) async {}

  @override
  Future<List<Project>> getProjects() async => [];

  @override
  Future<List<Project>> getPendingProjects() async => [];

  @override
  Future<List<PendingProjectData>> getPendingProjectsWithMetadata() async => [];

  @override
  Future<void> saveProject(Project project, {bool pendingSync = true}) async {}

  @override
  Future<void> markAsSynced(String projectId) async {}

  @override
  Future<void> updateLastModified(String projectId) async {}

  @override
  Future<Project?> getProjectById(String projectId) async => null;

  @override
  Future<void> clearAll() async {}
}
