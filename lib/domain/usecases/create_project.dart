import '../entities/project_entity.dart';
import '../repositories/project_repository.dart';

/// Caso de uso específico para la acción de crear un nuevo proyecto.
class CreateProject {
  // 1. Al igual que GetProjects, depende del CONTRATO (ProjectRepository), no de una implementación concreta.
  final ProjectRepository repository;

  // 2. El constructor exige que se le proporcione un repositorio para poder funcionar.
  CreateProject(this.repository);

  /// Ejecuta el caso de uso.
  /// A diferencia de GetProjects, este método SÍ necesita parámetros: el proyecto a crear.
  Future<void> call(Project project) async {
    // 3. Aquí es donde podrías añadir lógica de negocio ANTES de guardar.
    //    Por ejemplo, validaciones de datos.
    //    if (project.name.isEmpty) {
    //      throw ArgumentError('El nombre del proyecto no puede estar vacío.');
    //    }
    //    if (project.endDate.isBefore(project.startDate)) {
    //      throw ArgumentError('La fecha de fin no puede ser anterior a la de inicio.');
    //    }
    
    // 4. Llama al método correspondiente en el repositorio para que este se encargue de la parte de los datos.
    return await repository.createProject(project);
  }
}

