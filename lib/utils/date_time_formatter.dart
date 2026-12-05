/// Stored instants use UTC. Bogotá currently observes UTC-05:00 year-round.
/// Converting through UTC makes display independent of the device time zone.
String formatDateTime(DateTime value) {
  final bogota = value.toUtc().subtract(const Duration(hours: 5));
  String twoDigits(int number) => number.toString().padLeft(2, '0');
  return '${twoDigits(bogota.day)}/${twoDigits(bogota.month)}/${bogota.year} '
      '${twoDigits(bogota.hour)}:${twoDigits(bogota.minute)} (Bogotá)';
}
