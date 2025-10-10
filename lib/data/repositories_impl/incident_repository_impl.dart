import '../../domain/entities/incident_entity.dart';
import '../../domain/repositories/incident_repository.dart';
import '../datasources/remote/mock_incident_datasource.dart';
import '../models/incident_model.dart';
import '../../domain/entities/user_entity.dart';
import '../models/user_model.dart';

class IncidentRepositoryImpl implements IncidentRepository {
  final IncidentDataSource dataSource;

  IncidentRepositoryImpl(this.dataSource);

  @override
  Future<List<Incident>> getIncidentsForProject(String projectId) async {
    try {
      final incidentModels = await dataSource.getIncidentsForProject(projectId);
      return incidentModels;
    } catch (e) {
      throw Exception('Error al obtener las incidencias: $e');
    }
  }

  @override
  Future<void> createIncident(Incident incident) async {
    try {
      // Convertimos la entidad del dominio a un modelo de datos.
      final incidentModel = IncidentModel(
        id: incident.id,
        projectId: incident.projectId,
        description: incident.description,
        author: incident.author,
        reportedDate: incident.reportedDate,
        status: incident.status,
        imageUrls: incident.imageUrls, assignedToId: '', assignedTo: '', closingNote: '',
      );
      await dataSource.createIncident(incidentModel);
    } catch (e) {
      throw Exception('Error al crear la incidencia: $e');
    }
  }

  @override
  Future<Incident> getIncidentById(String incidentId) async {
    try {
      final incidentModel = await dataSource.getIncidentById(incidentId);
      return incidentModel; // Es compatible porque IncidentModel extiende Incident
    } catch (e) {
      throw Exception('Error al obtener la incidencia: $e');
    }
  }


  @override
  Future<Incident> assignIncident(String incidentId, User user) async {
    // Convertimos la entidad User a un UserModel que el datasource entiende.
    final userModel = UserModel(id: user.id, name: user.name, email: user.email, role: user.role);
    return await dataSource.assignIncident(incidentId, userModel);
  }

  @override
  Future<Incident> closeIncident(String incidentId, String closingNote) async {
    return await dataSource.closeIncident(incidentId, closingNote);
  }
}
