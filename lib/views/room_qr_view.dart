import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../models/room.dart';
import '../services/qr_code_service.dart';

class RoomQrView extends StatelessWidget {
  const RoomQrView({required this.room, super.key});

  final Room room;

  @override
  Widget build(BuildContext context) {
    final payload = QrCodeService.roomPayload(room.qrToken);
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Código QR de sala')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Column(
              children: [
                Text(
                  room.name,
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                const SizedBox(height: 6),
                Text(room.code),
                const SizedBox(height: 24),
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: QrImageView(
                      data: payload,
                      version: QrVersions.auto,
                      size: 240,
                      backgroundColor: colors.surface,
                      eyeStyle: QrEyeStyle(color: colors.onSurface),
                      dataModuleStyle: QrDataModuleStyle(
                        color: colors.onSurface,
                      ),
                      semanticsLabel: 'Código QR para reportar en ${room.name}',
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  'Escanea este código para abrir el mapa de la sala y reportar '
                  'una falla.',
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                Text(
                  'QR temporal del modo de demostración. Un QR productivo '
                  'debe estar asociado a un token persistente del servidor.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
