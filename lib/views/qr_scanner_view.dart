import 'dart:async';

import 'package:flutter/material.dart';

import '../services/user_administration_service.dart';

import 'package:mobile_scanner/mobile_scanner.dart';

import '../controllers/incident_controller.dart';
import '../controllers/room_controller.dart';
import '../services/auth_service.dart';
import '../models/room.dart';
import '../widgets/error_state.dart';
import 'room_map_view.dart';
import 'support_login_view.dart';

class QrScannerView extends StatefulWidget {
  const QrScannerView({
    required this.roomController,
    required this.incidentController,
    required this.authService,
    this.userAdministrationService,
    this.autoStart = true,
    super.key,
  });

  final RoomController roomController;
  final IncidentController incidentController;
  final AuthService authService;
  final UserAdministrationService? userAdministrationService;
  final bool autoStart;

  @override
  State<QrScannerView> createState() => _QrScannerViewState();
}

class _QrScannerViewState extends State<QrScannerView>
    with WidgetsBindingObserver {
  late final MobileScannerController _scannerController;
  bool _handlingResult = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scannerController = MobileScannerController(
      autoStart: widget.autoStart,
      detectionSpeed: DetectionSpeed.noDuplicates,
      formats: const [BarcodeFormat.qrCode],
    );
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    unawaited(_scannerController.dispose());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!widget.autoStart || !_scannerController.value.hasCameraPermission) {
      return;
    }
    if (state == AppLifecycleState.resumed && !_handlingResult) {
      unawaited(_scannerController.start());
    } else if (state != AppLifecycleState.resumed) {
      unawaited(_scannerController.stop());
    }
  }

  Future<void> _handleDetection(BarcodeCapture capture) async {
    if (_handlingResult) return;

    String? value;
    for (final barcode in capture.barcodes) {
      if (barcode.rawValue != null) {
        value = barcode.rawValue;
        break;
      }
    }
    if (value == null) return;

    _handlingResult = true;
    Room? room;
    try {
      room = await widget.roomController.roomFromQrPayload(value);
    } catch (_) {
      if (mounted) {
        _handlingResult = false;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'No se pudo consultar la sala. Revisa la conexión e intenta de nuevo.',
            ),
          ),
        );
      }
      return;
    }
    if (room != null) {
      final resolvedRoom = room;
      await _scannerController.stop();
      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(
          builder: (_) => RoomMapView(
            room: resolvedRoom,
            roomController: widget.roomController,
            incidentController: widget.incidentController,
          ),
        ),
      );
      return;
    }

    await _scannerController.stop();
    if (!mounted) return;
    await showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(Icons.qr_code_2),
        title: const Text('Código QR no reconocido'),
        content: const Text(
          'El código no corresponde a una sala disponible. Revisa el QR e '
          'inténtalo de nuevo.',
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Volver a escanear'),
          ),
        ],
      ),
    );
    if (mounted) {
      _handlingResult = false;
      await _scannerController.start();
    }
  }

  @override
  Widget build(BuildContext context) {
    final compactActions = MediaQuery.sizeOf(context).width < 360;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Escanear sala'),
        actions: [
          if (compactActions)
            PopupMenuButton<String>(
              tooltip: 'Opciones de cámara',
              onSelected: (action) {
                if (action == 'torch') {
                  _scannerController.toggleTorch();
                } else if (action == 'camera') {
                  _scannerController.switchCamera();
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'torch',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.flashlight_on_outlined),
                    title: Text('Linterna'),
                  ),
                ),
                PopupMenuItem(
                  value: 'camera',
                  child: ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.cameraswitch_outlined),
                    title: Text('Cambiar cámara'),
                  ),
                ),
              ],
            )
          else ...[
            IconButton(
              tooltip: 'Encender o apagar linterna',
              onPressed: () => _scannerController.toggleTorch(),
              icon: const Icon(Icons.flashlight_on_outlined),
            ),
            IconButton(
              tooltip: 'Cambiar cámara',
              onPressed: () => _scannerController.switchCamera(),
              icon: const Icon(Icons.cameraswitch_outlined),
            ),
          ],
          IconButton(
            tooltip: 'Acceso Soporte Técnico',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SupportLoginView(
                  authService: widget.authService,
                  userAdministrationService: widget.userAdministrationService,
                  roomController: widget.roomController,
                  incidentController: widget.incidentController,
                ),
              ),
            ),
            icon: const Icon(Icons.support_agent),
          ),
        ],
      ),
      body: ListenableBuilder(
        listenable: widget.roomController,
        builder: (context, _) {
          if (widget.roomController.isLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (widget.roomController.loadError case final error?) {
            return ErrorState(
              title: 'No se pudieron validar los códigos QR',
              message: error,
              onRetry: widget.roomController.load,
            );
          }
          final colors = Theme.of(context).colorScheme;
          return LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Reporta una falla',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Escanea el QR de la sala para elegir el computador.',
                        style: Theme.of(context).textTheme.bodyLarge
                            ?.copyWith(color: colors.onSurfaceVariant),
                      ),
                      const SizedBox(height: 24),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: SizedBox(
                          height: (constraints.maxHeight * 0.52).clamp(
                            220.0,
                            440.0,
                          ),
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              const ColoredBox(color: Color(0xFF102B30)),
                              MobileScanner(
                                controller: _scannerController,
                                onDetect: _handleDetection,
                                errorBuilder: (context, error) => ColoredBox(
                                  color: colors.surfaceContainer,
                                  child: SingleChildScrollView(
                                    padding: const EdgeInsets.all(24),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          Icons.no_photography_outlined,
                                          size: 36,
                                          color: colors.primary,
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Activa la cámara',
                                          style: Theme.of(context)
                                              .textTheme
                                              .titleLarge,
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 8),
                                        const Text(
                                          'Permite el acceso a la cámara en los ajustes del dispositivo y vuelve a intentarlo.',
                                          textAlign: TextAlign.center,
                                        ),
                                        const SizedBox(height: 16),
                                        OutlinedButton.icon(
                                          onPressed: () =>
                                              _scannerController.start(),
                                          icon: const Icon(Icons.refresh),
                                          label: const Text(
                                            'Volver a intentar',
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                                overlayBuilder: (context, constraints) =>
                                    ValueListenableBuilder(
                                      valueListenable: _scannerController,
                                      builder: (context, state, _) {
                                        if (state.error != null) {
                                          return const SizedBox.shrink();
                                        }
                                        return IgnorePointer(
                                          child: Center(
                                            child: SizedBox.square(
                                              dimension:
                                                  (constraints.maxWidth - 48)
                                                      .clamp(100.0, 230.0),
                                              child: DecoratedBox(
                                                decoration: BoxDecoration(
                                                  border: Border.all(
                                                    color: Colors.white,
                                                    width: 3,
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(24),
                                                ),
                                                child: const Center(
                                                  child: Icon(
                                                    Icons.qr_code_2_rounded,
                                                    color: Colors.white70,
                                                    size: 48,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        );
                                      },
                                    ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(
                            Icons.info_outline_rounded,
                            size: 22,
                            color: colors.primary,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Busca el código QR en la entrada de tu sala. No necesitas iniciar sesión.',
                              style: Theme.of(context).textTheme.bodyMedium
                                  ?.copyWith(color: colors.onSurfaceVariant),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),
                      FilledButton.tonalIcon(
                        onPressed: () => Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => SupportLoginView(
                              authService: widget.authService,
                              userAdministrationService:
                                  widget.userAdministrationService,
                              roomController: widget.roomController,
                              incidentController: widget.incidentController,
                            ),
                          ),
                        ),
                        icon: const Icon(Icons.support_agent_rounded),
                        label: const Text('Acceso a soporte'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
