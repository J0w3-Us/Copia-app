import 'package:equatable/equatable.dart';

/// Entidad que representa el resumen del dashboard con métricas KPI
/// y actividad reciente para el panel de administrador
class DashboardSummary extends Equatable {
  final int activeProjects;
  final int completedProjects;
  final int openIncidents;
  final int assignedIncidents;
  final int closedIncidents;
  final int totalUsers;
  final List<RecentActivity> recentActivity;

  const DashboardSummary({
    required this.activeProjects,
    required this.completedProjects,
    required this.openIncidents,
    required this.assignedIncidents,
    required this.closedIncidents,
    required this.totalUsers,
    required this.recentActivity,
  });

  @override
  List<Object?> get props => [
    activeProjects,
    completedProjects,
    openIncidents,
    assignedIncidents,
    closedIncidents,
    totalUsers,
    recentActivity,
  ];
}

/// Entidad para representar actividad reciente en el dashboard
class RecentActivity extends Equatable {
  final String id;
  final String
  type; // 'project_created', 'incident_opened', 'incident_closed', etc.
  final String description;
  final String projectName;
  final DateTime timestamp;
  final String? userId;
  final String? userName;

  const RecentActivity({
    required this.id,
    required this.type,
    required this.description,
    required this.projectName,
    required this.timestamp,
    this.userId,
    this.userName,
  });

  @override
  List<Object?> get props => [
    id,
    type,
    description,
    projectName,
    timestamp,
    userId,
    userName,
  ];
}
