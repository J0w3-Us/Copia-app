import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../providers/project_provider.dart';
import 'package:go_router/go_router.dart';
import '../widgets/project_list_item.dart';
import '../../../../core//widgets/data_state_view.dart';
import '../../../../features/auth/presentation/providers/auth_provider.dart';

class ProjectListScreen extends StatefulWidget {
  const ProjectListScreen({super.key});

  @override
  State<ProjectListScreen> createState() => _ProjectListScreenState();
}

class _ProjectListScreenState extends State<ProjectListScreen> {
  // 1. initState se llama una sola vez cuando el widget se inserta en el árbol.
  @override
  void initState() {
    super.initState();
    // 2. Usamos addPostFrameCallback para asegurarnos de que el contexto esté disponible.
    //    Llamamos a 'fetchProjects' para cargar los datos tan pronto como la pantalla esté lista.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<ProjectProvider>().fetchProjects();
    });
  }

  @override
  Widget build(BuildContext context) {
    // Obtenemos el authProvider para leer el rol del usuario.
    final authProvider = context.watch<AuthProvider>();

    return Scaffold(
      appBar: MainAppBar(
        title: 'Proyectos - Strop',
        showLogout: true, // ya incluye el botón de logout
      ),
      // 1. Reemplazamos el 'body' con un 'Consumer' que escucha los cambios en ProjectProvider.
      body: Consumer<ProjectProvider>(
        builder: (context, provider, child) {
          return DataStateView(
            isLoading: provider.isLoading,
            error: provider.error,
            data: provider.projects,
            emptyMessage: 'No se encontraron proyectos. ¡Añade uno!',
            contentBuilder: (projects) {
              return ListView.builder(
                itemCount: projects.length,
                itemBuilder: (context, index) {
                  return ProjectListItem(project: projects[index]);
                },
              );
            },
          );
        },
      ),
      // 2. Añadimos el FloatingActionButton.
      floatingActionButton: authProvider.isAdmin
          ? FloatingActionButton(
              onPressed: () {
                // 3. Usamos GoRouter para navegar a la ruta '/add-project'.
                //    Usamos `push` en lugar de `go` para que la pantalla añadida pueda
                //    ser cerrada con `pop()` desde AddProjectScreen.
                context.push('/add-project');
              },
              child: const Icon(Icons.add),
            )
          : null, // Si no es admin, el botón simplemente no existe.
    );
  }
}
