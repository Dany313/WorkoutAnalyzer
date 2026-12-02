import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/presentation/widgets/app_card.dart';
import '../../../../core/presentation/widgets/confirm_delete_dialog.dart';
import '../../../../core/presentation/widgets/confirm_discard_dialog.dart';
import '../../../../core/utils/format.dart';
import '../../domain/entities/workout_log.dart';
import '../bloc/workout_log_cubit.dart';
import 'log_editor.dart';
import 'log_text.dart';

/// Storico di un esercizio, dal più recente. Tocca per modificare,
/// scorri verso sinistra per eliminare.
class LogHistoryList extends StatelessWidget {
  /// Dal più vecchio al più recente (verrà mostrato al contrario).
  final List<WorkoutLog> logs;

  const LogHistoryList({super.key, required this.logs});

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
                Text('Storico', style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                const Spacer(),
                if (items.isNotEmpty) Text(items.length == 1 ? '1 allenamento' : '${items.length} allenamenti', style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(height: 8),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Nessun allenamento registrato.',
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
                message: 'Eliminare l’allenamento del ${formatDate(log.date)}?',
              ),
              onDismissed: (_) => context.read<WorkoutLogCubit>().delete(log.id),
              child: ListTile(
                minVerticalPadding: 10,
                title: Text(formatDateWithWeekday(log.date), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(
                  [describeLog(log), if (log.note != null) '“${log.note}”'].join('\n'),
                ),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => showLogEditSheet(context, log),
              ),
            ),
        ],
      ),
    );
  }
}

/// Modifica una registrazione esistente in un pannello dal basso.
/// Se ci sono modifiche non salvate, chiudere il pannello chiede conferma.
Future<void> showLogEditSheet(BuildContext context, WorkoutLog log) {
  final cubit = context.read<WorkoutLogCubit>();
  var dirty = false;
  return showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    enableDrag: false,
    builder: (sheetContext) => StatefulBuilder(
      builder: (sheetContext, setSheetState) => PopScope(
        canPop: !dirty,
        onPopInvoked: (didPop) async {
          if (didPop) return;
          if (await confirmDiscard(sheetContext) && sheetContext.mounted) {
            setSheetState(() => dirty = false);
            Navigator.pop(sheetContext);
          }
        },
        child: Padding(
          padding: EdgeInsets.only(
            left: 20,
            right: 20,
            top: 24,
            bottom: MediaQuery.of(sheetContext).viewInsets.bottom + 16,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  log.exerciseName,
                  style: Theme.of(sheetContext).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                LogEditor(
                  initialSets: log.sets,
                  initialRest: log.restSeconds,
                  initialDate: log.date,
                  initialNote: log.note,
                  saveLabel: 'Salva modifiche',
                  onDirtyChanged: (d) => setSheetState(() => dirty = d),
                  onCancel: () {
                    setSheetState(() => dirty = false);
                    Navigator.pop(sheetContext);
                  },
                  onSave: (r) async {
                    final ok = await cubit.save(log.copyWith(
                      sets: r.sets,
                      restSeconds: r.restSeconds,
                      date: r.date,
                      note: r.note,
                    ));
                    if (ok && sheetContext.mounted) {
                      setSheetState(() => dirty = false);
                      Navigator.pop(sheetContext);
                    }
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}
