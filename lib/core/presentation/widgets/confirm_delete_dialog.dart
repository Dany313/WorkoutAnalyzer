import 'package:flutter/material.dart';

class ConfirmDeleteDialog extends StatelessWidget {
  final String message;

  const ConfirmDeleteDialog({super.key, this.message = 'Sei sicuro di voler eliminare?'});

  static Future<bool> show(BuildContext context, {String? message}) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => message == null
          ? const ConfirmDeleteDialog()
          : ConfirmDeleteDialog(message: message),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Conferma eliminazione'),
      content: Text(message),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Annulla'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Elimina'),
        ),
      ],
    );
  }
}
