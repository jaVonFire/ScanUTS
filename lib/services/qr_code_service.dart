import 'dart:math';

class QrCodeService {
  const QrCodeService._();

  static String createSecureToken({int byteLength = 32}) {
    final random = Random.secure();
    return List<int>.generate(
      byteLength,
      (_) => random.nextInt(256),
    ).map((byte) => byte.toRadixString(16).padLeft(2, '0')).join();
  }

  static String roomPayload(String token) => 'scanuts://room/$token';

  static String? tokenFromPayload(String value) {
    final uri = Uri.tryParse(value);
    if (uri == null ||
        uri.scheme != 'scanuts' ||
        uri.host != 'room' ||
        uri.pathSegments.length != 1) {
      return null;
    }

    final token = uri.pathSegments.single;
    if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(token)) return null;
    return token;
  }
}
