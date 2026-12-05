class IncidentHistoryEntry {
  const IncidentHistoryEntry({
    required this.action,
    required this.createdAt,
    this.actorName,
    this.actorId,
    this.actorRole,
  });

  final String action;
  final DateTime createdAt;
  final String? actorName;
  final String? actorId;
  final String? actorRole;
}
