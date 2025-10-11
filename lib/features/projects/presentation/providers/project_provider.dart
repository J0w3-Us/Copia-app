import 'package:flutter/foundation.dart';
import '../../../../domain/entities/project_entity.dart';
import '../../../../domain/usecases/get_projects.dart';
import '../../../../domain/usecases/create_project.dart';

/// Gestiona el estado de la pantalla que muestra la lista de proyectos.
class ProjectProvider extends ChangeNotifier {
  final GetProjects _getProjects;
  final CreateProject _createProject;

  // Constructor que recibe el caso de uso.
  ProjectProvider(this._getProjects, this._createProject);

  // --- ESTADO DE LA UI ---
  bool _isLoading = false;
  bool _isCreating = false;
  List<Project> _projects = [];
  String? _error;

  // --- GETTERS PÚBLICOS ---
  // Los widgets escucharán estos getters para reconstruirse.
  bool get isLoading => _isLoading;
  bool get isCreating => _isCreating;
  List<Project> get projects => _projects;
  String? get error => _error;

  /// Método para obtener la lista de proyectos.
  Future<void> fetchProjects() async {
    // 1. Inicia el estado de carga y notifica a los widgets.
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // 2. Llama al caso de uso para obtener los datos.
      _projects = await _getProjects.call();
    } catch (e) {
      // 3. Si hay un error, lo guarda en el estado.
      _error = e.toString();
    } finally {
      // 4. Finaliza el estado de carga y notifica a los widgets para que se actualicen.
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Método para crear un nuevo proyecto.
  Future<bool> createProject(Project project) async {
    _isCreating = true;
    _error = null;
    notifyListeners();

    try {
      // 6. Llama al caso de uso para crear el proyecto.
      await _createProject.call(project);
      // 7. Si tiene éxito, refresca la lista de proyectos para incluir el nuevo.
      await fetchProjects();
      return true; // Devuelve true en caso de éxito.
    } catch (e) {
      _error = e.toString();
      return false; // Devuelve false en caso de error.
    } finally {
      _isCreating = false;
      notifyListeners();
    }
  }

  Project? _selectedProject;
  Project? get selectedProject => _selectedProject;

  void selectProject(Project project) {
    _selectedProject = project;
    notifyListeners();
  }
}
