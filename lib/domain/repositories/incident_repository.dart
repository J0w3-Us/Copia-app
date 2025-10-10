import 'package:strop_app_v2/domain/entities/user_entity.dart';
import '../entities/incident_entity.dart';

abstract class IncidentRepository {
  /// Obtiene una lista de incidencias para un proyecto específico.
  Future<List<Incident>> getIncidentsForProject(String projectId);

  /// Crea una nueva incidencia.
  Future<void> createIncident(Incident incident);

  /// Obtiene una única incidencia por su ID.
  Future<Incident> getIncidentById(String incidentId);

  /// Asigna una incidencia a un usuario específico.
  Future<Incident> assignIncident(String incidentId, User user);

  /// Cierra una incidencia, añadiendo una nota de cierre.
  Future<Incident> closeIncident(String incidentId, String closingNote);
}