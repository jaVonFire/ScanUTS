import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../widgets/session_scope.dart';

import 'package:flutter/rendering.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';

import '../controllers/room_controller.dart';
import '../models/room.dart';
import '../services/auth_service.dart';
import '../services/qr_code_service.dart';
import '../widgets/error_state.dart';

class RoomQrView extends StatefulWidget {
  const RoomQrView({
    required this.room,
    required this.roomController,
    required this.authService,
    super.key,
  });

  final Room room;
  final RoomController roomController;
  final AuthService authService;

  @override
  State<RoomQrView> createState() => _RoomQrViewState();
}

class _RoomQrViewState extends State<RoomQrView> {
  bool _isRegenerating = false;
  bool _isSharing = false;
  final _qrImageKey = GlobalKey();
  final _shareButtonKey = GlobalKey();

  Future<void> _shareQr(Room room) async {
    if (_isSharing) return;
    setState(() => _isSharing = true);
    try {
      final renderObject = _qrImageKey.currentContext?.findRenderObject();
      if (renderObject is! RenderRepaintBoundary) {
        throw StateError('El código QR aún no está listo.');
      }

      final image = await renderObject.toImage(pixelRatio: 4);
      try {
        final imageData = await image.toByteData(
          format: ui.ImageByteFormat.png,
        );
        if (imageData == null) {
          throw StateError('No se pudo preparar la imagen del código QR.');
        }

        final shareRenderObject = _shareButtonKey.currentContext
            ?.findRenderObject();
        final shareBox = shareRenderObject is RenderBox
            ? shareRenderObject
            : null;
        await SharePlus.instance.share(
          ShareParams(
            files: [
              XFile.fromData(
                imageData.buffer.asUint8List(
                  imageData.offsetInBytes,
                  imageData.lengthInBytes,
                ),
                mimeType: 'image/png',
              ),
            ],
            fileNameOverrides: ['scanuts-${room.code}-qr.png'],
            title: 'Código QR de ${room.name}',
            text:
                '${room.name} · ${room.code}\n'
                'Escanea para reportar una falla en esta sala.',
            sharePositionOrigin: shareBox == null
                ? null
                : shareBox.localToGlobal(Offset.zero) & shareBox.size,
          ),
        );
      } finally {
        image.dispose();
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('No se pudo compartir el código QR.')),
        );
      }
    } finally {
      if (mounted) setState(() => _isSharing = false);
    }
  }

  Future<void> _regenerate(Room room) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Regenerar código QR'),
        content: const Text(
          'El QR actual dejará de funcionar. Tendrás que imprimir o compartir '
          'el nuevo código con los usuarios de la sala.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Regenerar'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    setState(() => _isRegenerating = true);
    try {
      await widget.roomController.regenerateRoomQr(room.id);
    } catch (error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('No se pudo regenerar el QR: $error')),
        );
      }
    } finally {
      if (mounted) setState(() => _isRegenerating = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    SessionScope.observe(context);
    if (!widget.authService.canManageRooms) {
      return const Scaffold(
        body: Center(child: Text('Inicia sesión para ver el QR de la sala.')),
      );
    }
    final colors = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Código QR de sala')),
      body: ListenableBuilder(
        listenable: widget.roomController,
        builder: (context, _) {
          if (widget.roomController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (widget.roomController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudo cargar el código QR',
              message: error,
              onRetry: widget.roomController.load,
            );
          }
          final room =
              widget.roomController.roomById(widget.room.id) ?? widget.room;
          final payload = QrCodeService.roomPayload(room.qrToken);
          return Center(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final maxContentWidth = constraints.maxWidth
                    .clamp(0.0, 440.0)
                    .toDouble();
                final qrSize = (maxContentWidth - 80)
                    .clamp(120.0, 260.0)
                    .toDouble();
                return SingleChildScrollView(
                  padding: const EdgeInsets.all(20),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 440),
                    child: Column(
                      children: [
                        Text(
                          room.name,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          room.code,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 18),
                        RepaintBoundary(
                          key: _qrImageKey,
                          child: Card(
                            color: Colors.white,
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: QrImageView(
                                data: payload,
                                version: QrVersions.auto,
                                size: qrSize,
                                backgroundColor: Colors.white,
                                eyeStyle: const QrEyeStyle(color: Colors.black),
                                dataModuleStyle: const QrDataModuleStyle(
                                  color: Colors.black,
                                ),
                                semanticsLabel:
                                    'Código QR para ${room.name}, sala ${room.code}',
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 14),
                        const Text(
                          'Escanea para reportar una falla en esta sala',
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 18),
                        OutlinedButton.icon(
                          key: _shareButtonKey,
                          onPressed: _isSharing ? null : () => _shareQr(room),
                          icon: _isSharing
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.share_outlined),
                          label: Text(
                            _isSharing ? 'Preparando...' : 'Compartir QR',
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Desde el menú del dispositivo puedes enviarlo o imprimirlo.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        const SizedBox(height: 18),
                        FilledButton.icon(
                          onPressed: _isRegenerating
                              ? null
                              : () => _regenerate(room),
                          icon: _isRegenerating
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const Icon(Icons.refresh),
                          label: Text(
                            _isRegenerating ? 'Regenerando...' : 'Regenerar QR',
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'El QR anterior quedará invalidado al confirmar.',
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: colors.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}
