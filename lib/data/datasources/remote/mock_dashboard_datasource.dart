import '../../../domain/entities/dashboard_summary_entity.dart';
import '../../../domain/entities/incident_entity.dart';
import 'mock_incident_datasource.dart';
import 'mock_project_datasource.dart';

abstract class DashboardDataSource {
  Future<DashboardSummary> getDashboardSummary();
}

class MockDashboardDataSource implements DashboardDataSource {
  // ¡Importante! Depende de las otras fuentes de datos para obtener los datos crudos.
  final MockProjectDataSource projectDataSource;
  final MockIncidentDataSource incidentDataSource;

  MockDashboardDataSource(this.projectDataSource, this.incidentDataSource);

  @override
  Future<DashboardSummary> getDashboardSummary() async {
    await Future.delayed(const Duration(milliseconds: 700)); // Simular carga

    // En un caso real, haríamos llamadas a la API. Aquí, accedemos a los datos simulados.
    final projects = await projectDataSource.getProjects();
    final allIncidents = incidentDataSource.getAllIncidentsForSummary(); // Necesitaremos añadir este método.

    // Calculamos los KPIs
    final openIncidents = allIncidents.where((i) => i.status == IncidentStatus.open).length;
    final closedIncidents = allIncidents.where((i) => i.status == IncidentStatus.closed).length;
    // Simulamos un número fijo de usuarios
    return DashboardSummary(
      activeProjects: projects.length,
      openIncidents: openIncidents,
      closedIncidents: closedIncidents,
      totalUsers: 5, // Valor simulado
    );
  }
}