import 'package:flutter/material.dart';

import '../services/user_administration_service.dart';
import '../widgets/session_scope.dart';

import 'package:flutter/services.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../models/component_status.dart';
import '../models/incident.dart';
import '../models/incident_status.dart';
import '../models/resource_summary.dart';
import 'user_administration_view.dart';
import '../services/auth_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_state.dart';
import '../widgets/incident_list_tile.dart';
import '../widgets/responsive_page.dart';
import 'incident_detail_view.dart';
import 'rooms_view.dart';

enum _IncidentFilter {
  all,
  unassigned,
  underReview,
  inProgress,
  resolved,
  closed,
}

class SupportHomeView extends StatefulWidget {
  const SupportHomeView({
    required this.roomController,
    required this.incidentController,
    required this.authService,
    this.userAdministrationService,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService authService;
  final UserAdministrationService? userAdministrationService;

  @override
  State<SupportHomeView> createState() => _SupportHomeViewState();
}

class _SupportHomeViewState extends State<SupportHomeView> {
  final _searchController = TextEditingController();
  _IncidentFilter _filter = _IncidentFilter.all;
  String _query = '';
  final Set<String> _knownIncidentIds = {};
  bool _soundEnabled = true;

  @override
  void initState() {
    super.initState();
    _knownIncidentIds.addAll(
      widget.incidentController.incidents.map((incident) => incident.id),
    );
    widget.incidentController.addListener(_onIncidentsChanged);
  }

  void _onIncidentsChanged() {
    final unseen = widget.incidentController.incidents
        .where((incident) => _knownIncidentIds.add(incident.id))
        .toList();
    if (unseen.isEmpty) return;
    if (mounted) setState(() {});
    if (_soundEnabled && widget.authService.isSupportSignedIn) {
      SystemSound.play(SystemSoundType.alert);
    }
  }

  @override
  void dispose() {
    widget.incidentController.removeListener(_onIncidentsChanged);
    _searchController.dispose();
    super.dispose();
  }

  int _priority(Incident incident) {
    final room = widget.roomController.roomById(incident.roomId);
    final workstation = room?.workstationById(incident.workstationId);
    if (workstation?.statusFor(incident.component) ==
        ComponentStatus.quarantined) {
      return 0;
    }
    if (incident.escalatedToAdministrator &&
        widget.authService.canManageUsers) {
      return 0;
    }
    if (incident.status == IncidentStatus.reported &&
        incident.assignedTechnicianId == null) {
      return 1;
    }
    if (incident.status == IncidentStatus.underReview) return 2;
    if (incident.status == IncidentStatus.assigned) return 3;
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
        _IncidentFilter.underReview =>
          incident.status == IncidentStatus.underReview,
        _IncidentFilter.inProgress =>
          incident.status == IncidentStatus.assigned,
        _IncidentFilter.resolved => incident.status == IncidentStatus.resolved,
        _IncidentFilter.closed => incident.status == IncidentStatus.closed,
      };
      if (!matchesFilter) return false;
      if (query.isEmpty) return true;
      return incident.roomCode.toLowerCase().contains(query) ||
          incident.computerCode.contains(query) ||
          incident.id.toLowerCase().contains(query) ||
          incident.component.label.toLowerCase().contains(query) ||
          incident.description.toLowerCase().contains(query) ||
          (incident.assignedTechnicianName?.toLowerCase().contains(query) ??
              false);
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
          authService: widget.authService,
        ),
      ),
    );
  }

  Future<void> _signOut() async {
    await widget.authService.signOut();
    if (mounted) Navigator.of(context).popUntil((route) => route.isFirst);
  }

  void _handleMenuAction(String action) {
    if (!widget.authService.isSupportSignedIn) return;
    switch (action) {
      case 'rooms':
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RoomsView(
              roomController: widget.roomController,
              incidentController: widget.incidentController,
              authService: widget.authService,
            ),
          ),
        );
      case 'users':
        if (!widget.authService.canManageUsers) return;
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => UserAdministrationView(
              authService: widget.authService,
              service: widget.userAdministrationService,
            ),
          ),
        );
      case 'sound':
        setState(() => _soundEnabled = !_soundEnabled);
      case 'sign_out':
        _signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    return Scaffold(
      appBar: AppBar(
        title: const Text('Panel de soporte'),
        actions: [
          PopupMenuButton<String>(
            tooltip: 'Opciones de soporte',
            onSelected: _handleMenuAction,
            itemBuilder: (context) => [
              if (widget.authService.canManageUsers)
                const PopupMenuItem(
                  value: 'users',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.manage_accounts_outlined),
                    title: Text('Usuarios'),
                  ),
                ),
              const PopupMenuItem(
                value: 'rooms',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.meeting_room_outlined),
                  title: Text('Mapas de salas'),
                ),
              ),
              PopupMenuItem(
                value: 'sound',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    _soundEnabled
                        ? Icons.volume_up_outlined
                        : Icons.volume_off_outlined,
                  ),
                  title: Text(
                    _soundEnabled ? 'Silenciar alertas' : 'Activar alertas',
                  ),
                ),
              ),
              const PopupMenuItem(
                value: 'sign_out',
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.logout),
                  title: Text('Cerrar sesión'),
                ),
              ),
            ],
            icon: const Icon(Icons.more_vert),
          ),
        ],
      ),
      body: widget.authService.isSupportSignedIn
          ? _buildIncidentList(context)
          : const Center(
              child: Text('La sesión de soporte ya no está activa.'),
            ),
    );
  }

  Widget _buildIncidentList(BuildContext context) {
    return ResponsivePage(
      child: ListenableBuilder(
        listenable: Listenable.merge([
          widget.incidentController,
          widget.roomController,
        ]),
        builder: (context, _) {
          final incidents = widget.incidentController.incidents;
          final visible = _visibleIncidents(incidents);
          final pending = incidents
              .where(
                (item) =>
                    (item.status == IncidentStatus.reported ||
                        item.status == IncidentStatus.underReview) &&
                    widget.roomController
                            .roomById(item.roomId)
                            ?.workstationById(item.workstationId)
                            ?.statusFor(item.component) !=
                        ComponentStatus.quarantined,
              )
              .length;
          final quarantined = incidents.where((incident) {
            final room = widget.roomController.roomById(incident.roomId);
            final workstation = room?.workstationById(incident.workstationId);
            return workstation?.statusFor(incident.component) ==
                ComponentStatus.quarantined;
          }).length;

          if (widget.incidentController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (widget.incidentController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudo cargar la bandeja',
              message: error,
              onRetry: widget.incidentController.load,
            );
          }

          final resources = ResourceSummary.fromRooms(
            widget.roomController.rooms,
          );
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Text(
                'Bandeja de atención',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 6),
              Text(
                'Organiza los reportes de tus salas.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 16),
              if (widget.authService.canManageUsers) ...[
                Text(
                  'Recursos activos: ${resources.activeCount}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 12),
                Text(
                  'Recursos con fallas',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                if (resources.failures.isEmpty)
                  const Text('No hay recursos con fallas activas.'),
                for (final item in resources.failures)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.computer_outlined),
                    title: Text('${item.roomName} · PC ${item.computerCode}'),
                  ),
                const SizedBox(height: 20),
              ],
              if (!widget.authService.canManageUsers)
                LayoutBuilder(
                  builder: (context, constraints) {
                    final cardWidth = constraints.maxWidth < 380
                        ? constraints.maxWidth
                        : (constraints.maxWidth - 10) / 2;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        SizedBox(
                          width: cardWidth,
                          child: _SummaryCard(
                            label: 'Pendientes',
                            value: pending.toString(),
                            icon: Icons.pending_actions,
                          ),
                        ),
                        SizedBox(
                          width: cardWidth,
                          child: _SummaryCard(
                            label: 'En cuarentena',
                            value: quarantined.toString(),
                            icon: Icons.block_outlined,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              const SizedBox(height: 20),
              TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value),
                decoration: InputDecoration(
                  hintText: 'Buscar reportes',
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
              if (visible.isEmpty)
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
    );
  }

  String _filterLabel(_IncidentFilter filter) => switch (filter) {
    _IncidentFilter.all => 'Todas',
    _IncidentFilter.unassigned => 'Reportadas',
    _IncidentFilter.underReview => 'En revisión',
    _IncidentFilter.inProgress => 'En proceso',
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
        child: Row(
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(width: 12),
            Text(value, style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label, style: Theme.of(context).textTheme.labelLarge),
            ),
          ],
        ),
      ),
    );
  }
}
