import '../../domain/entities/project_entity.dart';
import '../../domain/repositories/project_repository.dart';
import '../datasources/remote/mock_project_datasource.dart';
import '../models/project_model.dart';

/// Esta clase es la implementación concreta del contrato ProjectRepository.
class ProjectRepositoryImpl implements ProjectRepository {
  final ProjectDataSource dataSource;

  // Recibe una instancia de la fuente de datos.
  ProjectRepositoryImpl(this.dataSource);

  @override
  Future<List<Project>> getProjects() async {
    try {
      // 1. Llama a la fuente de datos para obtener los modelos.
      final projectModels = await dataSource.getProjects();
      // 2. Devuelve los modelos. Como ProjectModel extiende Project, son compatibles.
      //    En un caso real, aquí podrías convertir de Modelo a Entidad si fueran diferentes.
      return projectModels;
    } catch (e) {
      // Aquí manejarías los errores (ej. de red).
      throw Exception('Error al obtener los proyectos: $e');
    }
  }

  @override
  Future<void> createProject(Project project) async {
    try {
      // 1. Convierte la entidad 'Project' a un 'ProjectModel'.
      //    Esto es necesario porque la fuente de datos solo entiende de modelos.
      final projectModel = ProjectModel(
        id: project.id,
        name: project.name,
        location: project.location,
        startDate: project.startDate,
        endDate: project.endDate,
      );
      // 2. Llama a la fuente de datos para crear el proyecto.
      await dataSource.createProject(projectModel);
    } catch (e) {
      // Manejo de errores.
      throw Exception('Error al crear el proyecto: $e');
    }
  }
}