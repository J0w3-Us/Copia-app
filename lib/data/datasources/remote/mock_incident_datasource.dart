import '../../models/incident_model.dart';
import '../../../../domain/entities/incident_entity.dart';
import '../../models/user_model.dart';

abstract class IncidentDataSource {
  Future<List<IncidentModel>> getIncidentsForProject(String projectId);
  Future<void> createIncident(IncidentModel incident);
  Future<IncidentModel> getIncidentById(String incidentId);
  Future<IncidentModel> assignIncident(String incidentId, UserModel user);
  Future<IncidentModel> closeIncident(String incidentId, String closingNote);
}

class MockIncidentDataSource implements IncidentDataSource {
  final List<IncidentModel> _incidents = [
    IncidentModel(
      id: '101',
      projectId: '1',
      description: 'Falta de material en el almacén A',
      author: 'Residente R.',
      reportedDate: DateTime(2025, 7, 20),
      status: IncidentStatus.open,
      imageUrls: [],
      assignedToId: '',
      assignedTo: '', closingNote: '',
    ),
    IncidentModel(
      id: '102',
      projectId: '1',
      description: 'Falla en la mezcladora de concreto',
      author: 'Cabo C.',
      reportedDate: DateTime(2025, 7, 21),
      status: IncidentStatus.assigned,
      imageUrls: [],
      assignedToId: '',
      assignedTo: '', closingNote: '',
    ),
    IncidentModel(
      id: 'super-01',
      projectId: '2',
      description: 'Permiso de construcción vencido',
      author: 'Ing. Superintendente',
      reportedDate: DateTime(2025, 6, 15),
      status: IncidentStatus.open,
      imageUrls: [],
      assignedToId: '',
      assignedTo: '', closingNote: '',
    ),
  ];

  List<IncidentModel> getAllIncidentsForSummary() {
    return _incidents;
  }

  @override
  Future<List<IncidentModel>> getIncidentsForProject(String projectId) async {
    await Future.delayed(const Duration(seconds: 1)); // Simular retraso de red
    return _incidents.where((i) => i.projectId == projectId).toList();
  }

  @override
  Future<void> createIncident(IncidentModel incident) async {
    await Future.delayed(
      const Duration(milliseconds: 800),
    ); // Simular retraso de red
    print('DataSource: Guardando nueva incidencia: ${incident.description}');
    _incidents.add(incident);
  }

  @override
  Future<IncidentModel> getIncidentById(String incidentId) async {
    await Future.delayed(const Duration(milliseconds: 500));
    print('DataSource: Buscando incidencia con ID: $incidentId');
    return _incidents.firstWhere(
      (i) => i.id == incidentId,
      orElse: () => throw Exception('Incidencia no encontrada'),
    );
  }

  @override
  Future<IncidentModel> assignIncident(
    String incidentId,
    UserModel user,
  ) async {
    await Future.delayed(const Duration(seconds: 1)); // Simular red

    // Buscamos el índice de la incidencia a actualizar.
    final index = _incidents.indexWhere((i) => i.id == incidentId);
    if (index != -1) {
      final originalIncident = _incidents[index];
      // Creamos una nueva instancia actualizada (simulando inmutabilidad).
      final updatedIncident = IncidentModel(
        id: originalIncident.id,
        projectId: originalIncident.projectId,
        description: originalIncident.description,
        author: originalIncident.author,
        reportedDate: originalIncident.reportedDate,
        imageUrls: originalIncident.imageUrls,
        status: IncidentStatus.assigned, // <-- Cambiamos el estado
        assignedTo: user.name, // <-- Asignamos el nombre
        assignedToId: user.id, closingNote: '', // <-- Asignamos el ID
      );
      // Reemplazamos el objeto antiguo por el nuevo en la lista.
      _incidents[index] = updatedIncident;
      return updatedIncident;
    } else {
      throw Exception('Incidencia no encontrada para asignar.');
    }
  }

  // AÑADIR ESTE NUEVO MÉTODO
  @override
  Future<IncidentModel> closeIncident(
    String incidentId,
    String closingNote,
  ) async {
    await Future.delayed(const Duration(seconds: 1)); // Simular red

    final index = _incidents.indexWhere((i) => i.id == incidentId);
    if (index != -1) {
      final originalIncident = _incidents[index];
      final updatedIncident = IncidentModel(
        id: originalIncident.id,
        projectId: originalIncident.projectId,
        description: originalIncident.description,
        author: originalIncident.author,
        reportedDate: originalIncident.reportedDate,
        imageUrls: originalIncident.imageUrls,
        status: IncidentStatus.closed, // <-- Cambiamos el estado
        assignedTo: originalIncident.assignedTo ?? '',
        assignedToId: originalIncident.assignedToId ?? '',
        closingNote: closingNote, // <-- Añadimos la nota
      );
      _incidents[index] = updatedIncident;
      return updatedIncident;
    } else {
      throw Exception('Incidencia no encontrada para cerrar.');
    }
  }
}
