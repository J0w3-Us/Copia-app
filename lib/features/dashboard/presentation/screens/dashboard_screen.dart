import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
// import '../../../../core/widgets/data_state_view.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../providers/dashboard_provider.dart';
import '../widgets/kpi_card.dart';
// import '../../../auth/presentation/providers/auth_provider.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<DashboardProvider>().fetchSummary();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: MainAppBar(
        title: 'Dashboard Ejecutivo',
        showLogout: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => context.read<DashboardProvider>().fetchSummary(),
          ),
        ],
      ),
      body: Consumer<DashboardProvider>(
        builder: (context, provider, child) {
          // Usamos nuestro DataStateView genérico, pero como no esperamos una lista, lo adaptamos.
          if (provider.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(child: Text('Error: ${provider.error}'));
          }
          if (provider.summary == null) {
            return const Center(child: Text('No hay datos disponibles.'));
          }

          final summary = provider.summary!;
          return RefreshIndicator(
            onRefresh: () => provider.fetchSummary(),
            child: GridView.count(
              padding: const EdgeInsets.all(16),
              crossAxisCount: 2,
              crossAxisSpacing: 16,
              mainAxisSpacing: 16,
              children: [
                KpiCard(
                  title: 'Proyectos Activos',
                  value: summary.activeProjects.toString(),
                  icon: Icons.business,
                  color: Colors.blue,
                ),
                KpiCard(
                  title: 'Incidencias Abiertas',
                  value: summary.openIncidents.toString(),
                  icon: Icons.warning,
                  color: Colors.orange,
                ),
                KpiCard(
                  title: 'Incidencias Cerradas',
                  value: summary.closedIncidents.toString(),
                  icon: Icons.check_circle,
                  color: Colors.green,
                ),
                KpiCard(
                  title: 'Usuarios Registrados',
                  value: summary.totalUsers.toString(),
                  icon: Icons.people,
                  color: Colors.purple,
                ),
                // Botón de navegación a la lista de proyectos
                KpiCard(
                  title: 'Ver Proyectos',
                  value: summary.activeProjects.toString(),
                  icon: Icons.list_alt,
                  color: Theme.of(context).colorScheme.primary,
                  onTap: () => context.push(
                    '/projects',
                  ), // Le pasamos la acción de navegar
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
