import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../../../domain/entities/project_entity.dart';

class ProjectListItem extends StatelessWidget {
  final Project project;

  const ProjectListItem({super.key, required this.project});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: ListTile(
        title: Text(project.name),
        subtitle: Text(project.location),
        trailing: const Icon(Icons.arrow_forward_ios),
        onTap: () {
          // La lógica de navegación se queda aquí, asociada al widget que la dispara.
          context.push('/project/${project.id}', extra: project.name);
        },
      ),
    );
  }
}