import '../entities/project_entity.dart';    // 1. Importamos lo que necesitamos.
import '../repositories/project_repository.dart';

// 2. Una clase simple que representa la acción "Obtener Proyectos".
class GetProjects {

  // 3. Depende del contrato (ProjectRepository), no de una implementación específica.
  //    Esto es clave para la arquitectura. No le importa si los datos vienen de internet o de una base de datos local.
  final ProjectRepository repository;

  // 4. El constructor requiere que le pasemos una implementación del repositorio.
  GetProjects(this.repository);

  // 5. El método 'call' es un estándar en Dart para hacer que una clase se comporte como una función.
  //    Cuando llamemos a 'getProjects()', este código se ejecutará.
  Future<List<Project>> call() async {
    // 6. Simplemente llama al método correspondiente del repositorio.
    //    Si hubiera reglas de negocio (ej. filtrar proyectos activos), irían aquí.
    return await repository.getProjects();
  }
}