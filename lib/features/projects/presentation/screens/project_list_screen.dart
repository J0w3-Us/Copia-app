// lib/features/projects/presentation/screens/project_list_screen.dart
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/widgets/responsive_layout.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../providers/project_provider.dart';
import '../widgets/project_list_item.dart';
import '../../../../domain/entities/project_entity.dart';
import '../../../../core/widgets/list_data_view.dart';
import '../../../../core/widgets/data_state_handler.dart';
import '../../../../core/widgets/list_skeleton.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';
import '../widgets/project_detail_view.dart'; // Importa el nuevo widget

class ProjectListScreen extends StatefulWidget {
  final String? filter; // Parámetro de filtro desde query params

  const ProjectListScreen({super.key, this.filter});

  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProjectProvider>().fetchProjects();
      // Aplicar filtro si viene desde parámetros
      if (widget.filter != null) {
        context.read<ProjectProvider>().setFilter(widget.filter!);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return const ResponsiveLayout(
      mobileBody: _ProjectListMobileView(),
      desktopBody: _ProjectListWebView(),
    );
  }
}

// WIDGET PRIVADO PARA VISTA MÓVIL
class _ProjectListMobileView extends StatelessWidget {
  const _ProjectListMobileView();

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final projectProvider = context.watch<ProjectProvider>();

    return Scaffold(
      appBar: MainAppBar(
        title: _getScreenTitle(context),
        showLogout: false, // El logout ahora está en el MainShell web
        actions: [
          if (projectProvider.currentFilter != null)
            TextButton.icon(
              onPressed: () => projectProvider.clearFilter(),
              icon: const Icon(Icons.clear),
              label: const Text('Limpiar filtro'),
            ),
        ],
      ),
      body: ListDataView<Project>(
        isLoading: projectProvider.isLoading,
        error: projectProvider.error,
        data: projectProvider.projects,
        onRefresh: () async => context.read<ProjectProvider>().fetchProjects(),
        onRetry: () => context.read<ProjectProvider>().fetchProjects(),
        itemBuilder: (context, project, index) => ProjectListItem(
          project: project,
          onTap: () =>
              context.push('/project/${project.id}', extra: project.name),
          onDelete: authProvider.isAdmin
              ? () => _showDeleteDialog(context, project)
              : null,
          showSyncIndicator:
              false, // TODO: Implementar lógica de sincronización
          incidentCount: 0, // TODO: Obtener conteo real desde la base de datos
        ),
        emptyBuilder: () => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No hay proyectos.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.push('/add-project'),
                child: const Text('Crear proyecto'),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: authProvider.isAdmin
          ? FloatingActionButton(
              onPressed: () => context.push('/add-project'),
              child: const Icon(Icons.add),
            )
          : null,
    );
  }
}

// WIDGET PRIVADO PARA VISTA WEB
class _ProjectListWebView extends StatelessWidget {
  const _ProjectListWebView();

  @override
  Widget build(BuildContext context) {
    final projectProvider = context.watch<ProjectProvider>();
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: AppBar(
        title: Text(_getScreenTitle(context)),
        automaticallyImplyLeading: false, // Sin botón de atrás
        actions: [
          Consumer<ProjectProvider>(
            builder: (context, provider, child) {
              if (provider.currentFilter != null) {
                return TextButton.icon(
                  onPressed: () => provider.clearFilter(),
                  icon: const Icon(Icons.clear),
                  label: const Text('Limpiar filtro'),
                );
              }
              return const SizedBox.shrink();
            },
          ),
          if (authProvider.isAdmin)
            Padding(
              padding: const EdgeInsets.only(right: 16.0),
              child: ElevatedButton.icon(
                onPressed: () => context.push('/add-project'),
                icon: const Icon(Icons.add),
                label: const Text('Nuevo Proyecto'),
              ),
            ),
        ],
      ),
      body: DataStateHandler<List<Project>>(
        isLoading: projectProvider.isLoading,
        error: projectProvider.error,
        data: projectProvider.projects,
        loadingBuilder: () => const ListSkeleton(),
        errorBuilder: (err) => Center(
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text('Ocurrió un error: $err', textAlign: TextAlign.center),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () =>
                      context.read<ProjectProvider>().fetchProjects(),
                  child: const Text('Reintentar'),
                ),
              ],
            ),
          ),
        ),
        emptyBuilder: () => Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('No hay proyectos.'),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => context.push('/add-project'),
                child: const Text('Crear proyecto'),
              ),
            ],
          ),
        ),
        contentBuilder: (projects) {
          return Row(
            children: [
              SizedBox(
                width: 350,
                child: ListView.builder(
                  itemCount: projects.length,
                  itemBuilder: (context, index) {
                    final project = projects[index];
                    return ProjectListItem(
                      project: project,
                      isSelected:
                          projectProvider.selectedProject?.id == project.id,
                      onTap: () => context
                          .read<ProjectProvider>()
                          .selectProject(project),
                      onDelete: authProvider.isAdmin
                          ? () => _showDeleteDialog(context, project)
                          : null,
                      showSyncIndicator:
                          false, // TODO: Implementar lógica de sincronización
                      incidentCount:
                          0, // TODO: Obtener conteo real desde la base de datos
                    );
                  },
                ),
              ),
              const VerticalDivider(width: 1),
              Expanded(
                child: projectProvider.selectedProject != null
                    ? ProjectDetailView(
                        project: projectProvider.selectedProject!,
                      )
                    : const Center(child: Text('Selecciona un proyecto')),
              ),
            ],
          );
        },
      ),
    );
  }
}

// --- FUNCIONES HELPER GLOBALES ---

String _getScreenTitle(BuildContext context) {
  final provider = context.watch<ProjectProvider>();
  final filter = provider.currentFilter;

  switch (filter) {
    case 'active':
      return 'Proyectos Activos';
    case 'completed':
      return 'Proyectos Completados';
    default:
      return 'Proyectos';
  }
}

void _showDeleteDialog(BuildContext context, Project project) {
  showDialog(
    context: context,
    builder: (BuildContext context) {
      return AlertDialog(
        title: const Text('Eliminar Proyecto'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '¿Estás seguro de que quieres eliminar el proyecto "${project.name}"?',
            ),
            const SizedBox(height: 8),
            const Text(
              'Esta acción no se puede deshacer.',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.w500),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              _deleteProject(context, project);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              foregroundColor: Colors.white,
            ),
            child: const Text('Eliminar'),
          ),
        ],
      );
    },
  );
}

void _deleteProject(BuildContext context, Project project) {
  // TODO: Implementar eliminación de proyecto
  // Debería:
  // 1. Verificar que no hay incidencias activas (error 409)
  // 2. Llamar al DeleteProject usecase
  // 3. Actualizar la lista local
  // 4. Mostrar mensaje de confirmación o error

  ScaffoldMessenger.of(context).showSnackBar(
    const SnackBar(
      content: Text('Funcionalidad de eliminación en desarrollo'),
      backgroundColor: Colors.orange,
    ),
  );
}
