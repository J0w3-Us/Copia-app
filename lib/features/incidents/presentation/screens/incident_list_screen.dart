import 'package:flutter/material.dart';
// import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
// import 'package:strop_app_v2/domain/entities/incident_entity.dart';
import '../../../../core/widgets/main_app_bar.dart';
import '../providers/incident_provider.dart';
import 'package:go_router/go_router.dart';
import '../widgets/incident_list_item.dart';
import '../../../../core/widgets/data_state_view.dart';

class IncidentListScreen extends StatefulWidget {
  final String projectId;
  final String projectName;

  const IncidentListScreen({
    super.key,
    required this.projectId,
    required this.projectName,
  });

  @override
  State<IncidentListScreen> createState() => _IncidentListScreenState();
}

class _IncidentListScreenState extends State<IncidentListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<IncidentProvider>().fetchIncidents(widget.projectId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<IncidentProvider>();

    return Scaffold(
      appBar: MainAppBar(
        title: 'Incidencias: ${widget.projectName}',
        showBack: true,
      ),
      body: DataStateView(
        isLoading: provider.isLoading,
        error: provider.error,
        data: provider.incidents,
        emptyMessage: 'No hay incidencias para este proyecto.',
        contentBuilder: (incidents) {
          return ListView.builder(
            itemCount: incidents.length,
            itemBuilder: (context, index) {
              return IncidentListItem(incident: incidents[index]);
            },
          );
        },
      ),
      // AÑADIR ESTE WIDGET
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          context.push('/project/${widget.projectId}/add-incident');
        },
        child: const Icon(Icons.add),
      ),
    );
  }
}
