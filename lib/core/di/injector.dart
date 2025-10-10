import 'package:get_it/get_it.dart';
import '../../data/datasources/remote/mock_project_datasource.dart';
import '../../data/repositories_impl/project_repository_impl.dart';
import '../../domain/repositories/project_repository.dart';
import '../../domain/usecases/close_incident.dart';
import '../../domain/usecases/create_project.dart';
import '../../domain/usecases/get_projects.dart';
import '../../features/projects/presentation/providers/project_provider.dart';
import '../../data/datasources/remote/mock_incident_datasource.dart';
import '../../data/repositories_impl/incident_repository_impl.dart';
import '../../domain/repositories/incident_repository.dart';
import '../../domain/usecases/get_incidents_for_project.dart';
import '../../features/incidents/presentation/providers/incident_provider.dart';
import '../../domain/usecases/create_incident.dart';
import '../../domain/usecases/get_incident_by_id.dart';
import '../../domain/usecases/assign_incident.dart';
import '../../data/datasources/remote/mock_dashboard_datasource.dart';
import '../../data/repositories_impl/dashboard_repository_impl.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../../domain/usecases/get_dashboard_summary.dart';
import '../../features/dashboard/presentation/providers/dashboard_provider.dart';
import '../../data/datasources/remote/mock_auth_datasource.dart';
import '../../data/repositories_impl/auth_repository_impl.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login.dart';
import '../../domain/usecases/get_current_user.dart';
import '../../domain/usecases/logout.dart';
import '../../features/auth/presentation/providers/auth_provider.dart';

final GetIt sl = GetIt.instance;

Future<void> setupDependencies() async {
  // =================== DATOS ===================
  // Fuentes de Datos (DataSource)
  // Registramos MockProjectDataSource como un 'singleton perezoso'.
  // Solo se creará una instancia la primera vez que se solicite.
  sl.registerLazySingleton<ProjectDataSource>(() => MockProjectDataSource());
  sl.registerLazySingleton<IncidentDataSource>(() => MockIncidentDataSource());
  sl.registerLazySingleton<DashboardDataSource>(
    () => MockDashboardDataSource(
      sl<ProjectDataSource>() as MockProjectDataSource,
      sl<IncidentDataSource>() as MockIncidentDataSource,
    ),
  );
  sl.registerLazySingleton<AuthDataSource>(() => MockAuthDataSource());

  // Repositorios
  // Registramos la implementación (ProjectRepositoryImpl) pero usando el tipo
  // del contrato (ProjectRepository). Esto es crucial para el desacoplamiento.
  sl.registerLazySingleton<ProjectRepository>(
    () => ProjectRepositoryImpl(sl<ProjectDataSource>()),
  );
  sl.registerLazySingleton<IncidentRepository>(
    () => IncidentRepositoryImpl(sl<IncidentDataSource>()),
  );
  sl.registerLazySingleton<DashboardRepository>(
    () => DashboardRepositoryImpl(sl<DashboardDataSource>()),
  );
  sl.registerLazySingleton<AuthRepository>(() => AuthRepositoryImpl(sl()));

  // =================== DOMINIO ===================
  // Casos de Uso (UseCases)
  // Cada vez que se pida un caso de uso, se creará una nueva instancia.
  // Esto es bueno para casos de uso que pueden tener estado.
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
  // Registramos nuestro nuevo provider.
  sl.registerFactory(
    () => ProjectProvider(sl<GetProjects>(), sl<CreateProject>()),
  );
  sl.registerFactory(
    () => IncidentProvider(
      sl<GetIncidentsForProject>(),
      sl<CreateIncident>(),
      sl<GetIncidentById>(),
      sl<AssignIncident>(),
      sl<CloseIncident>(),
    ),
  );
  sl.registerFactory(() => DashboardProvider(sl<GetDashboardSummary>()));
  sl.registerLazySingleton(() => AuthProvider(sl<Login>(), sl<Logout>(), sl<GetCurrentUser>()));
}
