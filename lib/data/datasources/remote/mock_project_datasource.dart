import '../../models/project_model.dart';

/// Define el contrato para la fuente de datos de proyectos.
abstract class ProjectDataSource {
  Future<List<ProjectModel>> getProjects();
  Future<void> createProject(ProjectModel project);
}

/// Implementación de la fuente de datos que devuelve datos falsos (mock).
class MockProjectDataSource implements ProjectDataSource {
  // Una lista de proyectos hardcodeada que simula nuestra base de datos remota.
  final List<ProjectModel> _projects = [
    ProjectModel(
      id: '1',
      name: 'Construcción Torre Strop',
      location: 'Mérida, Yucatán',
      startDate: DateTime(2025, 1, 15),
      endDate: DateTime(2026, 8, 20),
    ),
    ProjectModel(
      id: '2',
      name: 'Remodelación Oficinas Centrales',
      location: 'Ciudad de México',
      startDate: DateTime(2025, 3, 1),
      endDate: DateTime(2025, 9, 30),
    ),
  ];

  @override
  Future<List<ProjectModel>> getProjects() async {
    // Simulamos un retraso de red de 1.5 segundos.
    await Future.delayed(const Duration(milliseconds: 1500));
    print('DataSource: Devolviendo proyectos simulados.');
    return _projects;
  }

  @override
  Future<void> createProject(ProjectModel project) async {
    // Simulamos un retraso de red de 1 segundo.
    await Future.delayed(const Duration(seconds: 1));
    print('DataSource: Creando proyecto simulado: ${project.name}');
    _projects.add(project);
  }
}