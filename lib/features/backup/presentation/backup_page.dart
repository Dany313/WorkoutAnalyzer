import 'package:flutter/material.dart';
import '../../library/presentation/library_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/presentation/widgets/app_card.dart';
import '../../../core/utils/format.dart';
import '../../workout/presentation/bloc/workout_cubit.dart';
import '../../workout/presentation/bloc/workout_state.dart';
import '../../workout/presentation/bloc/workout_log_cubit.dart';
import '../data/backup_store.dart';
import '../domain/backup_data.dart';
import '../domain/backup_reminder.dart';
import 'backup_cubit.dart';
import 'restore_sheet.dart';

/// 3 dic 2026
String longDate(DateTime d) => '${formatShortDate(d)} ${d.year}';

/// "oggi", "ieri", "9 giorni fa"
String daysAgo(DateTime d, DateTime now) {
  final days = daysBetween(d, now);
  if (days <= 0) return 'oggi';
  if (days == 1) return 'ieri';
  return '$days giorni fa';
}

/// Pagina "Backup e ripristino" (FR-01).
class BackupPage extends StatefulWidget {
  /// Testo di un backup già letto (es. scelto dal dialog "Importa Piano"):
  /// la pagina apre subito l'anteprima di ripristino.
  final String? initialText;

  const BackupPage({super.key, this.initialText});

  @override
  State<BackupPage> createState() => _BackupPageState();
}

class _BackupPageState extends State<BackupPage> {
  @override
  void initState() {
    super.initState();
    final text = widget.initialText;
    if (text != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        if (!mounted) return;
        final cubit = context.read<BackupCubit>();
        await _guard(() async => _preview(await cubit.parseText(text)));
      });
    }
  }

  BackupCubit get _cubit => context.read<BackupCubit>();

  void _snack(String text, {SnackBarAction? action, bool error = false}) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(text),
      action: action,
      backgroundColor: error ? Theme.of(context).colorScheme.error : null,
    ));
  }

  /// Esegue un'operazione mostrando un messaggio comprensibile in caso di errore.
  Future<void> _guard(Future<void> Function() work, {VoidCallback? retry}) async {
    try {
      await work();
    } on BackupFormatException catch (e) {
      if (!mounted) return;
      _snack(
        e.message,
        error: true,
        action: e.error == BackupError.tooNew
            ? SnackBarAction(label: 'Aggiorna', textColor: Colors.white, onPressed: () => context.push('/updates'))
            : null,
      );
    } catch (e) {
      debugPrint('Backup: $e');
      if (!mounted) return;
      final message = e is BackupFailure ? e.message : 'Qualcosa è andato storto. Riprova.';
      _snack(
        message,
        error: true,
        action: retry == null ? null : SnackBarAction(label: 'Riprova', textColor: Colors.white, onPressed: retry),
      );
    }
  }

  Future<void> _save() => _guard(() async {
        if (await _cubit.saveBackup() && mounted) _snack('Backup salvato ✓');
      }, retry: _save);

  Future<void> _share() => _guard(_cubit.shareBackup, retry: _share);

  Future<void> _csv() => _guard(() async {
        if (await _cubit.exportCsv() && mounted) _snack('Storico esportato ✓');
      }, retry: _csv);

  Future<void> _pick() => _guard(() async {
        final data = await _cubit.pickBackup();
        if (data != null) await _preview(data);
      });

  Future<void> _preview(BackupData data) async {
    if (!mounted) return;
    final current = await _cubit.current();
    if (!mounted) return;
    final choice = await showRestoreSheet(context, data: data, current: current);
    if (choice == null || !mounted) return;
    await _guard(() async {
      final result = await _cubit.restore(data, replace: choice == RestoreMode.replace);
      await _afterRestore(result, replace: choice == RestoreMode.replace);
    });
  }

  Future<void> _restoreSafety() => _guard(() async {
        final result = await _cubit.restoreSafetyCopy();
        await _afterRestore(result, replace: true);
      });

  Future<void> _afterRestore(RestoreResult result, {required bool replace}) async {
    if (!mounted) return;
    final workouts = context.read<WorkoutCubit>();
    final history = context.read<WorkoutLogCubit>();
    try {
      // Collega alla libreria ciò che arriva da backup senza collegamenti.
      await context.read<LibraryCubit>().linkAll();
    } catch (e) {
      debugPrint('Collegamento libreria dopo il ripristino: $e');
    }
    await Future.wait([workouts.loadPlans(), history.load()]);
    if (!mounted) return;
    final plans = result.plans == 1 ? '1 scheda' : '${result.plans} schede';
    final logs = result.logs == 1 ? '1 allenamento' : '${result.logs} allenamenti';
    _snack(replace ? 'Ripristinati $plans e $logs' : 'Ripristinati $plans e $logs nuovi');
    context.go('/');
  }

  @override
  Widget build(BuildContext context) {
    final state = context.watch<BackupCubit>().state;
    final theme = Theme.of(context);
    final hasData = context.select<WorkoutLogCubit, bool>((c) => c.state.logs.isNotEmpty) ||
        context.select<WorkoutCubit, bool>((c) => c.state.maybeWhen(loaded: (p) => p.isNotEmpty, orElse: () => false));
    final now = _cubit.clock();
    final busy = state.busy;
    final idle = busy == BackupAction.none;

    final last = state.lastBackupAt;
    final lastText = last == null ? 'Mai fatto' : '${longDate(last)} (${daysAgo(last, now)})';

    return Scaffold(
      appBar: AppBar(title: const Text('Backup e ripristino')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(0, 16, 0, 32),
            children: [
              AppCard(
                child: _Section(
                  icon: Icons.save_alt,
                  title: 'Salva una copia',
                  subtitle: hasData
                      ? 'Tutte le schede e lo storico in un unico file.'
                      : 'Non ci sono ancora dati da salvare.',
                  children: [
                    Text('Ultimo backup: $lastText', style: theme.textTheme.bodyMedium),
                    const SizedBox(height: 16),
                    _BusyButton(
                      label: 'Crea backup',
                      icon: Icons.save_alt,
                      busy: busy == BackupAction.save,
                      onPressed: idle ? _save : null,
                      primary: true,
                    ),
                    const SizedBox(height: 4),
                    _BusyButton(
                      label: 'Invia a…',
                      icon: Icons.share,
                      busy: busy == BackupAction.share,
                      onPressed: idle ? _share : null,
                    ),
                  ],
                ),
              ),
              AppCard(
                child: _Section(
                  icon: Icons.settings_backup_restore,
                  title: 'Ripristina da un backup',
                  subtitle: 'Recupera schede e storico da un file salvato in precedenza.',
                  children: [
                    _BusyButton(
                      label: 'Scegli file…',
                      icon: Icons.folder_open,
                      busy: busy == BackupAction.read || busy == BackupAction.restore,
                      onPressed: idle ? _pick : null,
                      outlined: true,
                    ),
                  ],
                ),
              ),
              AppCard(
                child: _Section(
                  icon: Icons.table_chart_outlined,
                  title: 'Esporta lo storico in CSV',
                  subtitle: 'Per aprirlo con Excel o Fogli Google. Non serve per il ripristino.',
                  children: [
                    _BusyButton(
                      label: 'Esporta CSV',
                      icon: Icons.download,
                      busy: busy == BackupAction.csv,
                      onPressed: idle ? _csv : null,
                    ),
                  ],
                ),
              ),
              if (state.safetyCopyAt != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Copia di sicurezza del ${longDate(state.safetyCopyAt!)}, '
                        'creata prima dell\'ultimo ripristino.',
                        style: theme.textTheme.bodySmall,
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(minimumSize: const Size(44, 44), padding: EdgeInsets.zero),
                        onPressed: idle ? _restoreSafety : null,
                        icon: const Icon(Icons.undo),
                        label: const Text('Ripristina questa copia'),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final List<Widget> children;

  const _Section({required this.icon, required this.title, required this.subtitle, required this.children});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Icon(icon, color: theme.colorScheme.primary),
            const SizedBox(width: 12),
            Expanded(
              child: Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 4),
        Text(subtitle, style: theme.textTheme.bodySmall),
        const SizedBox(height: 12),
        ...children,
      ],
    );
  }
}

class _BusyButton extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool busy;
  final VoidCallback? onPressed;
  final bool primary;
  final bool outlined;

  const _BusyButton({
    required this.label,
    required this.icon,
    required this.busy,
    required this.onPressed,
    this.primary = false,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final style = ButtonStyle(minimumSize: WidgetStatePropertyAll(const Size.fromHeight(48)));
    final iconWidget = busy
        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
        : Icon(icon);
    final text = Text(label);
    if (primary) return FilledButton.icon(style: style, onPressed: onPressed, icon: iconWidget, label: text);
    if (outlined) return OutlinedButton.icon(style: style, onPressed: onPressed, icon: iconWidget, label: text);
    return TextButton.icon(style: style, onPressed: onPressed, icon: iconWidget, label: text);
  }
}
