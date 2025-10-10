import '../entities/incident_entity.dart';
import '../repositories/incident_repository.dart';

class GetIncidentsForProject {
  final IncidentRepository repository;

  GetIncidentsForProject(this.repository);

  Future<List<Incident>> call(String projectId) async {
    // Aquí podríamos añadir lógica de negocio, como validar el formato del projectId.
    return await repository.getIncidentsForProject(projectId);
  }
}