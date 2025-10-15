import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
// import 'package:go_router/go_router.dart';
import '../../../../domain/entities/project_entity.dart';

class ProjectListItem extends StatelessWidget {
  final Project project;
  final VoidCallback onTap;
  final VoidCallback? onDelete;
  final bool isSelected;
  final bool showSyncIndicator;
  final int incidentCount;

  const ProjectListItem({
    super.key,
    required this.project,
    required this.onTap,
    this.onDelete,
    this.isSelected = false,
    this.showSyncIndicator = false,
    this.incidentCount = 0,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dateFormat = DateFormat('dd/MM/yyyy');
    final now = DateTime.now();
    final isActive = project.endDate.isAfter(now);
    final progress = _calculateProgress();

    return Card(
      color: isSelected ? theme.primaryColor.withAlpha(50) : null,
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header con nombre y acciones
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              project.name,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          // Indicador de sincronización
                          if (showSyncIndicator)
                            Tooltip(
                              message: 'Pendiente de sincronización',
                              child: Icon(
                                Icons.sync_problem,
                                size: 20,
                                color: Colors.orange[700],
                              ),
                            ),
                          // Status badge
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: isActive ? Colors.green : Colors.grey,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
                              isActive ? 'Activo' : 'Completado',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        project.location,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                // Acciones
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (onDelete != null)
                      IconButton(
                        icon: const Icon(Icons.delete_outline),
                        color: Colors.red[400],
                        onPressed: onDelete,
                        tooltip: 'Eliminar proyecto',
                      ),
                    IconButton(
                      icon: const Icon(Icons.arrow_forward_ios),
                      onPressed: onTap,
                      tooltip: 'Ver detalles',
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Información de fechas
            Row(
              children: [
                Icon(Icons.calendar_today, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  'Inicio: ${dateFormat.format(project.startDate)}',
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(width: 16),
                Icon(Icons.event, size: 16, color: Colors.grey[600]),
                const SizedBox(width: 8),
                Text(
                  'Fin: ${dateFormat.format(project.endDate)}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Barra de progreso
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Progreso',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    Text(
                      '${(progress * 100).toInt()}%',
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                LinearProgressIndicator(
                  value: progress,
                  backgroundColor: Colors.grey[300],
                  valueColor: AlwaysStoppedAnimation<Color>(
                    isActive ? theme.primaryColor : Colors.grey,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),

            // Conteo de incidencias
            Row(
              children: [
                Icon(
                  Icons.bug_report_outlined,
                  size: 16,
                  color: Colors.grey[600],
                ),
                const SizedBox(width: 8),
                Text(
                  '$incidentCount incidencia${incidentCount != 1 ? 's' : ''}',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  double _calculateProgress() {
    final now = DateTime.now();
    final total = project.endDate.difference(project.startDate).inDays;
    final elapsed = now.difference(project.startDate).inDays;

    if (elapsed <= 0) return 0.0;
    if (elapsed >= total) return 1.0;

    return elapsed / total;
  }
}
