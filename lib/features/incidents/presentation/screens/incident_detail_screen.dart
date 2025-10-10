import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../../core/widgets/custom_text_form_field.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../providers/incident_provider.dart';
import '../../../../core/widgets/detail_info_row.dart';
import '../../../../domain/entities/incident_entity.dart';
import '../../../../domain/entities/user_entity.dart';
import '../../../auth/presentation/providers/auth_provider.dart';

class IncidentDetailScreen extends StatefulWidget {
  final String incidentId;
  const IncidentDetailScreen({super.key, required this.incidentId});

  @override
  State<IncidentDetailScreen> createState() => _IncidentDetailScreenState();
}

class _IncidentDetailScreenState extends State<IncidentDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncidentProvider>().fetchIncidentById(widget.incidentId);
    });
  }

  final _closingNoteController = TextEditingController();
  // AÑADIR este método para mostrar un diálogo
  void _showCloseIncidentDialog(BuildContext context, Incident incident) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Cerrar Incidencia'),
        content: CustomTextFormField(
          controller: _closingNoteController,
          labelText: 'Nota de Cierre',
          maxLines: 3,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (_closingNoteController.text.trim().isEmpty) return;
              final success = await context
                  .read<IncidentProvider>()
                  .closeIncident(
                    incidentId: incident.id,
                    closingNote: _closingNoteController.text,
                  );
              if (success) {
                _closingNoteController.clear();
              }
              Navigator.of(ctx).pop();
            },
            child: const Text('Confirmar Cierre'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _closingNoteController.dispose(); // <-- AÑADIR
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncidentProvider>();
    final authProvider = context
        .watch<AuthProvider>(); // <-- Obtenemos el provider de Auth
    final incident = provider.selectedIncident;

    return Scaffold(
      appBar: MainAppBar(title: 'Detalle de Incidencia', showBack: true),
      body: Builder(
        builder: (context) {
          if (provider.isDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (provider.error != null) {
            return Center(child: Text('Error: ${provider.error}'));
          }
          if (incident == null) {
            return const Center(child: Text('No se encontró la incidencia.'));
          }
          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: ListView(
              children: [
                DetailInfoRow(
                  label: 'Descripción:',
                  value: incident.description,
                ),
                DetailInfoRow(label: 'Reportado por:', value: incident.author),
                DetailInfoRow(
                  label: 'Fecha:',
                  value: DateFormat(
                    'dd/MM/yyyy, hh:mm a',
                  ).format(incident.reportedDate),
                ),
                DetailInfoRow(
                  label: 'Estado:',
                  value: incident.status
                      .toString()
                      .split('.')
                      .last
                      .toUpperCase(),
                ),

                // AÑADIR: Mostrar a quién está asignada la incidencia.
                if (incident.assignedTo != null)
                  DetailInfoRow(
                    label: 'Asignada a:',
                    value: incident.assignedTo!,
                  ),

                // AÑADIR: Mostrar la nota de cierre si la incidencia está cerrada.
                if (incident.status == IncidentStatus.closed &&
                    incident.closingNote != null)
                  DetailInfoRow(
                    label: 'Nota de Cierre:',
                    value: incident.closingNote!,
                  ),

                // MODIFICAR: Lógica condicional para los botones de acción.
                _buildActionButtons(context, incident, authProvider.user),

                // AÑADIR esta sección para mostrar las imágenes
                if (incident.imageUrls.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  const Text(
                    'Evidencia:',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.grey,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    height: 200,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: incident.imageUrls.length,
                      itemBuilder: (context, index) {
                        // En un caso real, si la ruta es local (File), usaríamos Image.file.
                        // Como estamos simulando con URLs, usamos Image.network.
                        return Padding(
                          padding: const EdgeInsets.only(right: 8.0),
                          child: Image.network(
                            incident.imageUrls[index],
                            width: 200,
                            fit: BoxFit.cover,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // AÑADIR: Widget para construir los botones de acción dinámicamente.
  Widget _buildActionButtons(
    BuildContext context,
    Incident incident,
    User? currentUser,
  ) {
    final provider = context.watch<IncidentProvider>();
    final canAssign =
        incident.status == IncidentStatus.open &&
        (currentUser?.role == UserRole.resident ||
            currentUser?.role == UserRole.superintendent);
    final canClose =
        incident.status == IncidentStatus.assigned &&
        currentUser?.id == incident.assignedToId;

    if (provider.isAssigning || provider.isClosing) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16.0),
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Padding(
      padding: const EdgeInsets.only(top: 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (canAssign)
            ElevatedButton.icon(
              icon: const Icon(Icons.assignment_ind),
              label: const Text('Asignar Tarea'),
              onPressed: () {
                final mockWorker = const User(
                  id: 'res-01',
                  name: 'Arq. Residente de Obra',
                  email: 'residente@strop.com',
                  role: UserRole.resident,
                );
                provider.assignIncident(
                  incidentId: incident.id,
                  userToAssign: mockWorker,
                );
              },
            ),
          if (canClose) ...[
            const SizedBox(height: 8),
            ElevatedButton.icon(
              icon: const Icon(Icons.check_circle_outline),
              label: const Text('Marcar como Resuelta'),
              style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
              onPressed: () => _showCloseIncidentDialog(context, incident),
            ),
          ],
        ],
      ),
    );
  }
}
