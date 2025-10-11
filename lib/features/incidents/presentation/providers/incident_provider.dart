import 'package:flutter/foundation.dart';
import '../../../../domain/entities/incident_entity.dart';
import '../../../../domain/entities/user_entity.dart';
import '../../../../domain/usecases/close_incident.dart';
import '../../../../domain/usecases/get_incidents_for_project.dart';
import '../../../../domain/usecases/create_incident.dart';
import '../../../../domain/usecases/get_incident_by_id.dart';
import '../../../../domain/usecases/assign_incident.dart';

class IncidentProvider extends ChangeNotifier {
  final GetIncidentsForProject _getIncidents;
  final CreateIncident _createIncident;
  final GetIncidentById _getIncidentById;
  final AssignIncident _assignIncident;
  final CloseIncident _closeIncident;

  IncidentProvider(
    this._getIncidents,
    this._createIncident,
    this._getIncidentById,
    this._assignIncident,
    this._closeIncident,
  );

  bool _isLoading = false;
  bool _isCreating = false;
  bool _isDetailLoading = false;
  bool _isAssigning = false;
  bool _isClosing = false;
  List<Incident> _incidents = [];
  Incident? _selectedIncident;
  String? _error;
  Incident? _selectedIncidentForDetail;
  Incident? get selectedIncidentForDetail => _selectedIncidentForDetail;

  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;
  bool get isDetailLoading => _isDetailLoading;
  bool get isAssigning => _isAssigning;
  bool get isClosing => _isClosing;
  List<Incident> get incidents => _incidents;
  Incident? get selectedIncident => _selectedIncident;
  String? get error => _error;

  Future<bool> assignIncident({
    required String incidentId,
    required User userToAssign,
  }) async {
    _isAssigning = true;
    _error = null; // <-- De la opción 1: Limpia el error
    notifyListeners();

    try {
      final updated = await _assignIncident.call(
        incidentId: incidentId,
        userToAssign: userToAssign,
      );

      // <-- De la opción 1: Gestión de estado completa
      _selectedIncident = updated;
      final index = _incidents.indexWhere((i) => i.id == incidentId);
      if (index != -1) {
        _incidents[index] = updated;
      }

      return true; // <-- De la opción 2: Comunica el éxito
    } catch (e) {
      _error = e.toString();
      return false; // <-- De la opción 2: Comunica el fallo
    } finally {
      _isAssigning = false;
      notifyListeners();
    }
  }

  Future<void> fetchIncidents(String projectId) async {
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      _incidents = await _getIncidents.call(projectId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> createIncident(Incident incident) async {
    _isCreating = true;
    notifyListeners();
    try {
      await _createIncident.call(incident);
      await fetchIncidents(incident.projectId); // Refrescar la lista
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  Future<void> fetchIncidentById(String incidentId) async {
    _isDetailLoading = true;
    _error = null;
    _selectedIncident = null; // Limpiar el estado anterior
    notifyListeners();
    try {
      _selectedIncident = await _getIncidentById.call(incidentId);
    } catch (e) {
      _error = e.toString();
    } finally {
      _isDetailLoading = false;
      notifyListeners();
    }
  }

  // AÑADIR ESTE NUEVO MÉTODO
  Future<bool> closeIncident({
    required String incidentId,
    required String closingNote,
  }) async {
    _isClosing = true;
    notifyListeners();
    try {
      final updatedIncident = await _closeIncident.call(
        incidentId: incidentId,
        closingNote: closingNote,
      );
      _selectedIncident = updatedIncident;
      return true;
    } catch (e) {
      _error = e.toString();
      return false;
    } finally {
      _isClosing = false;
      notifyListeners();
    }
  }

  void selectIncidentForDetail(Incident incident) {
    _selectedIncidentForDetail = incident;
    notifyListeners();
  }
}
