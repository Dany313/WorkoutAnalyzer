import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../domain/backup_reminder.dart';
import 'backup_cubit.dart';

/// Promemoria gentile sulla home quando non si fa un backup da tempo.
class BackupReminderBanner extends StatelessWidget {
  const BackupReminderBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final cubit = context.watch<BackupCubit>();
    final state = cubit.state;
    final logCount = context.select<WorkoutLogCubit, int>((c) => c.state.logs.length);
    final now = cubit.clock();
    if (!state.loaded ||
        !shouldRemindBackup(
          logCount: logCount,
          lastBackupAt: state.lastBackupAt,
          dismissedAt: state.reminderDismissedAt,
          now: now,
        )) {
      return const SizedBox.shrink();
    }
    final theme = Theme.of(context);
    final last = state.lastBackupAt;
    final text = last == null
        ? 'Non hai ancora fatto un backup dei tuoi allenamenti.'
        : 'Non fai un backup da ${daysBetween(last, now)} giorni.';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Material(
        color: theme.colorScheme.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
          child: Row(
            children: [
              Icon(Icons.cloud_upload_outlined, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
              TextButton(
                style: TextButton.styleFrom(minimumSize: const Size(44, 44)),
                onPressed: () => context.push('/backup'),
                child: const Text('Fai backup'),
              ),
              IconButton(
                tooltip: 'Chiudi',
                icon: const Icon(Icons.close),
                onPressed: cubit.dismissReminder,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
