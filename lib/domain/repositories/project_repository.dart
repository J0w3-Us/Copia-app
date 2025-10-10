import '../entities/project_entity.dart'; // 1. Importamos nuestra entidad Project.

// 2. 'abstract class' significa que esto es un contrato, no una clase real que se pueda usar directamente.
//    Es una plantilla que otras clases deberán seguir.
abstract class ProjectRepository {

  // 3. Definimos una función llamada 'getProjects'.
  //    - 'Future<List<Project>>' significa: "Esta función tomará tiempo en completarse (Future)
  //      y, cuando termine, devolverá una lista de objetos Project".
  Future<List<Project>> getProjects();

  // 4. Definimos otra función llamada 'createProject'.
  //    - Recibe un objeto 'Project' como parámetro.
  //    - 'Future<void>' significa: "Esta función tomará tiempo en completarse y, cuando termine,
  //      no devolverá ningún dato".
  Future<void> createProject(Project project);
}