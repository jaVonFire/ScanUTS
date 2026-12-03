class IncidentHistoryEntry {
  const IncidentHistoryEntry({
    required this.action,
    required this.createdAt,
    this.actorName,
  });

  final String action;
  final DateTime createdAt;
  final String? actorName;
}
