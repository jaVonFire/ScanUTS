import 'package:flutter/material.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/incident_status.dart';
import '../widgets/empty_state.dart';
import '../widgets/incident_list_tile.dart';
import '../widgets/responsive_page.dart';
import 'incident_detail_view.dart';

enum _IncidentFilter { all, unassigned, inProgress, resolved, closed }

class SupportHomeView extends StatefulWidget {
  const SupportHomeView({
    required this.roomController,
    required this.incidentController,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;

  @override
  State<SupportHomeView> createState() => _SupportHomeViewState();
}

class _SupportHomeViewState extends State<SupportHomeView> {
  final _searchController = TextEditingController();
  _IncidentFilter _filter = _IncidentFilter.all;
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _priority(Incident incident) {
    final room = widget.roomController.roomById(incident.roomId);
    final workstation = room?.workstationById(incident.workstationId);
    if (workstation?.statusFor(incident.component) ==
        ComponentStatus.outOfService) {
      return 0;
    }
    if (incident.status == IncidentStatus.reported &&
        incident.assignedTechnicianId == null) {
      return 1;
    }
    if (incident.status == IncidentStatus.assigned) return 2;
    if (incident.status == IncidentStatus.underReview) return 3;
    if (incident.status == IncidentStatus.resolved) return 4;
    return 5;
  }

  List<Incident> _visibleIncidents(List<Incident> source) {
    final query = _query.trim().toLowerCase();
    final visible = source.where((incident) {
      final matchesFilter = switch (_filter) {
        _IncidentFilter.all => true,
        _IncidentFilter.unassigned =>
          incident.status == IncidentStatus.reported &&
              incident.assignedTechnicianId == null,
        _IncidentFilter.inProgress =>
          incident.status == IncidentStatus.assigned ||
              incident.status == IncidentStatus.underReview,
        _IncidentFilter.resolved => incident.status == IncidentStatus.resolved,
        _IncidentFilter.closed => incident.status == IncidentStatus.closed,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return incident.roomCode.toLowerCase().contains(query) ||
          incident.computerCode.contains(query) ||
          incident.id.toLowerCase().contains(query) ||
          incident.component.label.toLowerCase().contains(query);
    }).toList();
    visible.sort((a, b) {
      final byPriority = _priority(a).compareTo(_priority(b));
      return byPriority != 0 ? byPriority : b.createdAt.compareTo(a.createdAt);
    });
    return visible;
  }

  void _openIncident(Incident incident) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => IncidentDetailView(
          incidentId: incident.id,
          incidentController: widget.incidentController,
          roomController: widget.roomController,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Panel de soporte')),
      body: ResponsivePage(
        child: ListenableBuilder(
          listenable: widget.incidentController,
          builder: (context, _) {
            final incidents = widget.incidentController.incidents;
            final visible = _visibleIncidents(incidents);
            final pending = incidents
                .where(
                  (item) =>
                      item.status == IncidentStatus.reported ||
                      item.status == IncidentStatus.underReview,
                )
                .length;
            final outOfService = incidents.where((incident) {
              final room = widget.roomController.roomById(incident.roomId);
              final workstation = room?.workstationById(incident.workstationId);
              return workstation?.statusFor(incident.component) ==
                  ComponentStatus.outOfService;
            }).length;

            return ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text(
                  'Bandeja de atención',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 6),
                const Text('Datos locales de demostración'),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _SummaryCard(
                        label: 'Pendientes',
                        value: pending.toString(),
                        icon: Icons.pending_actions,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _SummaryCard(
                        label: 'Fuera de servicio',
                        value: outOfService.toString(),
                        icon: Icons.block_outlined,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                TextField(
                  controller: _searchController,
                  onChanged: (value) => setState(() => _query = value),
                  decoration: InputDecoration(
                    hintText: 'Buscar por sala, PC, componente o reporte',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Limpiar búsqueda',
                            onPressed: () {
                              _searchController.clear();
                              setState(() => _query = '');
                            },
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final filter in _IncidentFilter.values) ...[
                        ChoiceChip(
                          label: Text(_filterLabel(filter)),
                          selected: _filter == filter,
                          onSelected: (_) => setState(() => _filter = filter),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                if (widget.incidentController.isLoading)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.all(32),
                      child: CircularProgressIndicator(),
                    ),
                  )
                else if (visible.isEmpty)
                  const EmptyState(
                    title: 'No hay incidencias',
                    message: 'Los reportes que coincidan con este filtro aparecerán aquí.',
                  )
                else
                  for (final incident in visible) ...[
                    IncidentListTile(
                      incident: incident,
                      onTap: () => _openIncident(incident),
                    ),
                    const SizedBox(height: 10),
                  ],
              ],
            );
          },
        ),
      ),
    );
  }

  String _filterLabel(_IncidentFilter filter) => switch (filter) {
    _IncidentFilter.all => 'Todas',
    _IncidentFilter.unassigned => 'Sin asignar',
    _IncidentFilter.inProgress => 'En atención',
    _IncidentFilter.resolved => 'Resueltas',
    _IncidentFilter.closed => 'Cerradas',
  };
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
  });

  final String label;
  final String value;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon),
            const SizedBox(height: 10),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            Text(label, style: Theme.of(context).textTheme.labelMedium),
          ],
        ),
      ),
    );
  }
}
