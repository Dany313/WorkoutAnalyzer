import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../bloc/workout_log_cubit.dart';
import 'log_sheet.dart';
import 'log_text.dart';

/// Storico di un esercizio, dal più recente. Tocca una seduta per
/// modificarla o eliminarla (o scorri verso sinistra per eliminarla).
class LogHistoryList extends StatelessWidget {
  /// Dal più vecchio al più recente (verrà mostrato al contrario).
  final List<WorkoutLog> logs;

  /// Se presente, mostra il pulsante "Nuova seduta" nell'intestazione.
  final VoidCallback? onAdd;

  const LogHistoryList({super.key, required this.logs, this.onAdd});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = logs.reversed.toList();

    return AppCard(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.symmetric(vertical: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    items.isEmpty ? 'Storico' : 'Storico (${items.length})',
                    style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (onAdd != null)
                  TextButton.icon(
                    style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                    onPressed: onAdd,
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text('Nuova seduta'),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                onAdd != null
                    ? 'Nessuna seduta registrata. Usa la card qui sopra per oggi, o "Nuova seduta" per un giorno passato.'
                    : 'Nessuna seduta registrata.',
                style: theme.textTheme.bodyMedium?.copyWith(color: theme.textTheme.bodySmall?.color),
              ),
            ),
          for (final log in items)
            Dismissible(
              key: ValueKey(log.id),
              direction: DismissDirection.endToStart,
              background: Container(
                color: theme.colorScheme.error,
                alignment: Alignment.centerRight,
                padding: const EdgeInsets.only(right: 24),
                child: Icon(Icons.delete_outline, color: theme.colorScheme.onError),
              ),
              confirmDismiss: (_) => ConfirmDeleteDialog.show(
                context,
                message: 'Eliminare la seduta del ${formatDate(log.date)}?',
              ),
              onDismissed: (_) => context.read<WorkoutLogCubit>().delete(log.id),
              child: ListTile(
                minVerticalPadding: 10,
                title: Text(formatDateWithWeekday(log.date), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  [describeLog(log), if (log.note != null) '“${log.note}”'].join('\n'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLogSheet(context, log: log),
              ),
            ),
        ],
      ),
    );
  }
}
