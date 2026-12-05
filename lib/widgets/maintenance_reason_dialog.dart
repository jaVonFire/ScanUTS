import 'package:flutter/material.dart';

Future<String?> requestMaintenanceReason(
  BuildContext context, {
  required String title,
  required String message,
  required String action,
}) => showDialog<String>(
  context: context,
  builder: (_) =>
      _MaintenanceReasonDialog(title: title, message: message, action: action),
);

class _MaintenanceReasonDialog extends StatefulWidget {
  const _MaintenanceReasonDialog({
    required this.title,
    required this.message,
    required this.action,
  });
  final String title;
  final String message;
  final String action;
  @override
  State<_MaintenanceReasonDialog> createState() =>
      _MaintenanceReasonDialogState();
}

class _MaintenanceReasonDialogState extends State<_MaintenanceReasonDialog> {
  final _form = GlobalKey<FormState>();
  final _reason = TextEditingController();
  @override
  void dispose() {
    _reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    scrollable: true,
    title: Text(widget.title),
    content: Form(
      key: _form,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(widget.message),
          const SizedBox(height: 16),
          TextFormField(
            controller: _reason,
            maxLength: 500,
            minLines: 2,
            maxLines: 4,
            decoration: const InputDecoration(labelText: 'Motivo obligatorio'),
            validator: (value) => value == null || value.trim().isEmpty
                ? 'Escribe el motivo.'
                : null,
          ),
        ],
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: const Text('Cancelar'),
      ),
      FilledButton(
        onPressed: () {
          if (_form.currentState!.validate()) {
            Navigator.pop(context, _reason.text.trim());
          }
        },
        child: Text(widget.action),
      ),
    ],
  );
}
