import '../entities/incident_entity.dart';
import '../repositories/incident_repository.dart';

class CreateIncident {
  final IncidentRepository repository;

  CreateIncident(this.repository);

  Future<void> call(Incident incident) async {
    // Aquí es donde irían las validaciones de negocio.
    // Por ejemplo, asegurar que la descripción no esté vacía.
    if (incident.description.trim().isEmpty) {
      throw ArgumentError('La descripción de la incidencia no puede estar vacía.');
    }
    return await repository.createIncident(incident);
  }
}