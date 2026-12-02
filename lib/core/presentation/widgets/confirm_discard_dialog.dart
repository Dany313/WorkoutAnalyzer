import 'package:flutter/material.dart';

/// Chiede conferma prima di uscire perdendo dati non salvati.
/// Ritorna true se l'utente sceglie di uscire senza salvare.
Future<bool> confirmDiscard(BuildContext context, {String? message}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Allenamento non salvato'),
      content: Text(message ?? 'Hai modificato dei valori ma non hai premuto "Salva". Uscire senza salvare?'),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(true),
          child: const Text('Esci senza salvare'),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(false),
          child: const Text('Resta'),
        ),
      ],
    ),
  );
  return result ?? false;
}
