import 'package:flutter/material.dart';

import '../domain/backup_data.dart';
import 'backup_page.dart';

enum RestoreMode { merge, replace }

String _count(int n, String one, String many) => n == 1 ? '1 $one' : '$n $many';

/// Anteprima del backup scelto e scelta fra "Unisci" e "Sostituisci tutto".
/// Restituisce null se l'utente annulla.
Future<RestoreMode?> showRestoreSheet(
  BuildContext context, {
  required BackupData data,
  required BackupData current,
}) =>
    showModalBottomSheet<RestoreMode>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => _RestoreSheet(data: data, current: current),
    );

class _RestoreSheet extends StatefulWidget {
  final BackupData data;
  final BackupData current;

  const _RestoreSheet({required this.data, required this.current});

  @override
  State<_RestoreSheet> createState() => _RestoreSheetState();
}

class _RestoreSheetState extends State<_RestoreSheet> {
  RestoreMode _mode = RestoreMode.merge;

  Future<void> _confirm() async {
    if (_mode == RestoreMode.merge) {
      Navigator.pop(context, RestoreMode.merge);
      return;
    }
    final current = widget.current;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Sostituire tutti i dati?'),
        content: Text(
          'I dati attuali (${_count(current.plans.length, 'scheda', 'schede')}, '
          '${_count(current.logs.length, 'allenamento', 'allenamenti')}) verranno sostituiti. '
          'Ne salviamo prima una copia di sicurezza.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annulla')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Theme.of(ctx).colorScheme.error),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Sostituisci tutto'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) Navigator.pop(context, RestoreMode.replace);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final data = widget.data;
    final range = data.logRange;
    final replace = _mode == RestoreMode.replace;
    final wide = MediaQuery.sizeOf(context).width >= 600;
    final buttonSize = const Size(44, 48);

    final cancel = TextButton(
      style: TextButton.styleFrom(minimumSize: buttonSize),
      onPressed: () => Navigator.pop(context),
      child: const Text('Annulla'),
    );
    final restore = FilledButton(
      style: FilledButton.styleFrom(
        minimumSize: buttonSize,
        backgroundColor: replace ? theme.colorScheme.error : null,
        foregroundColor: replace ? theme.colorScheme.onError : null,
      ),
      onPressed: _confirm,
      child: Text(replace ? 'Sostituisci tutto' : 'Ripristina'),
    );

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Backup del ${longDate(data.createdAt)}${data.appVersion.isEmpty ? '' : ' · app ${data.appVersion}'}',
              style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text('•  ${_count(data.plans.length, 'scheda', 'schede')}'),
            Text(
              '•  ${_count(data.logs.length, 'allenamento registrato', 'allenamenti registrati')}'
              '${range == null ? '' : ' (dal ${longDate(range.$1)} al ${longDate(range.$2)})'}',
            ),
            const SizedBox(height: 16),
            Text('Come vuoi ripristinarlo?', style: theme.textTheme.titleSmall),
            const SizedBox(height: 4),
            RadioGroup<RestoreMode>(
              groupValue: _mode,
              onChanged: (m) => setState(() => _mode = m ?? _mode),
              child: const Column(
                children: [
                  RadioListTile<RestoreMode>(
                    value: RestoreMode.merge,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Unisci ai dati attuali'),
                    subtitle: Text('Aggiunge ciò che manca. Non cancella né modifica nulla.'),
                  ),
                  RadioListTile<RestoreMode>(
                    value: RestoreMode.replace,
                    contentPadding: EdgeInsets.zero,
                    title: Text('Sostituisci tutto'),
                    subtitle: Text('Cancella i dati attuali e mette quelli del backup.'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (wide)
              Row(mainAxisAlignment: MainAxisAlignment.end, children: [cancel, const SizedBox(width: 8), restore])
            else ...[
              restore,
              const SizedBox(height: 4),
              cancel,
            ],
          ],
        ),
      ),
    );
  }
}
