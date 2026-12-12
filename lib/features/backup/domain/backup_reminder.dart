/// Regole del promemoria di backup sulla home (FR-01 §5.3).
const reminderMinLogs = 10;
const reminderAfterDays = 30;
const reminderSnoozeDays = 14;

/// Giorni interi trascorsi da [from] a [now] (per data, non per ore).
int daysBetween(DateTime from, DateTime now) =>
    DateTime(now.year, now.month, now.day).difference(DateTime(from.year, from.month, from.day)).inDays;

bool shouldRemindBackup({
  required int logCount,
  required DateTime? lastBackupAt,
  required DateTime? dismissedAt,
  required DateTime now,
}) {
  if (logCount < reminderMinLogs) return false;
  if (lastBackupAt != null && daysBetween(lastBackupAt, now) <= reminderAfterDays) return false;
  if (dismissedAt != null && daysBetween(dismissedAt, now) < reminderSnoozeDays) return false;
  return true;
}
