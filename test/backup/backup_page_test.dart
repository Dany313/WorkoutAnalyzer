import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/presentation/library_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:workout_analyzer/core/database/database_helper.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
import 'package:workout_analyzer/features/backup/data/backup_files.dart';
import 'package:workout_analyzer/features/backup/data/backup_store.dart';
import 'package:workout_analyzer/features/backup/domain/backup_data.dart';
import 'package:workout_analyzer/features/backup/presentation/backup_cubit.dart';
import 'package:workout_analyzer/features/backup/presentation/backup_page.dart';
import 'package:workout_analyzer/features/backup/presentation/backup_reminder_banner.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_log.dart';
import 'package:workout_analyzer/features/workout/domain/entities/workout_plan.dart';
import 'package:workout_analyzer/features/workout/presentation/bloc/workout_cubit.dart';
import 'package:workout_analyzer/features/workout/presentation/bloc/workout_log_cubit.dart';
import '../helpers.dart';
import '../widgets/fakes.dart';
import 'backup_data_test.dart' show plan, sample;

/// Stesse regole di [BackupStore], ma sui repository finti dei test.
class FakeBackupStore implements BackupStore {
  final FakePlanRepository plans;
  final FakeLogRepository logs;
  final settings = <String, String>{};
  FakeBackupStore(this.plans, this.logs);

  @override
  DatabaseHelper get dbHelper => throw UnimplementedError();

  @override
  Future<BackupData> snapshot({required String appVersion, required DateTime now}) async => BackupData(
      appVersion: appVersion, createdAt: now, plans: plans.store.values.toList(), logs: logs.store.values.toList());

  @override
  Future<RestoreResult> merge(BackupData data) async {
    var p = 0, l = 0;
    for (final x in data.plans) {
      if (!plans.store.containsKey(x.id)) (plans.store[x.id] = x, p++);
    }
    for (final x in data.logs) {
      if (!logs.store.containsKey(x.id)) (logs.store[x.id] = x, l++);
    }
    return RestoreResult(p, l);
  }

  @override
  Future<RestoreResult> replaceAll(BackupData data) async {
    plans.store
      ..clear()
      ..addAll({for (final x in data.plans) x.id: x});
    logs.store
      ..clear()
      ..addAll({for (final x in data.logs) x.id: x});
    return RestoreResult(data.plans.length, data.logs.length);
  }

  @override
  Future<String?> getSetting(String key) async => settings[key];
  @override
  Future<void> setSetting(String key, String value) async => settings[key] = value;
}

class FakeBackupFiles implements BackupFiles {
  final saved = <String, Uint8List>{};
  String? toPick;
  String? safety;
  bool cancelSave = false;

  @override
  Future<bool> saveAs(String fileName, Uint8List bytes) async {
    if (cancelSave) return false;
    saved[fileName] = bytes;
    return true;
  }

  @override
  Future<void> share(String fileName, Uint8List bytes, String mimeType) async => saved['share:$fileName'] = bytes;
  @override
  Future<String?> pickText() async => toPick;
  @override
  Future<void> writeSafetyCopy(String text) async => safety = text;
  @override
  Future<String?> readSafetyCopy() async => safety;
}

void main() {
  final today = DateTime(2026, 12, 12, 10);

  Future<(BackupCubit, FakeBackupFiles, FakePlanRepository, FakeLogRepository)> pumpBackup(
    WidgetTester tester, {
    List<WorkoutPlan> plans = const [],
    List<WorkoutLog> logs = const [],
    String startAt = '/backup',
  }) async {
    usePhoneScreen(tester);
    final planRepo = FakePlanRepository(plans);
    final logRepo = FakeLogRepository(logs);
    final files = FakeBackupFiles();
    final backup = BackupCubit(
      store: FakeBackupStore(planRepo, logRepo),
      files: files,
      appVersion: () async => '1.6.0',
      clock: () => today,
      useIsolates: false,
    );
    final planCubit = WorkoutCubit(repository: planRepo);
    final logCubit = WorkoutLogCubit(repository: logRepo);
    await planCubit.loadPlans();
    await logCubit.load();
    await backup.load();
    final router = GoRouter(initialLocation: startAt, routes: [
      GoRoute(
        path: '/',
        builder: (_, __) => const Scaffold(body: Column(children: [BackupReminderBanner(), Text('HOME')])),
      ),
      GoRoute(path: '/backup', builder: (_, s) => BackupPage(initialText: s.extra as String?)),
    ]);
    await tester.pumpWidget(MultiBlocProvider(
      providers: [
        BlocProvider.value(value: planCubit),
        BlocProvider.value(value: logCubit),
        BlocProvider.value(value: backup),
        BlocProvider.value(
            value: LibraryCubit(library: FakeLibraryRepository(planRepo, logRepo), plans: planRepo, logs: logRepo)),
      ],
      child: MaterialApp.router(theme: AppTheme.lightTheme, routerConfig: router),
    ));
    await tester.pumpAndSettle();
    return (backup, files, planRepo, logRepo);
  }

  test('il lavoro pesante gira davvero in un isolate', () async {
    final files = FakeBackupFiles();
    final cubit = BackupCubit(
      store: FakeBackupStore(FakePlanRepository([plan()]), FakeLogRepository(sample().logs)),
      files: files,
      appVersion: () async => '1.6.0',
      clock: () => today,
    );
    expect(await cubit.saveBackup(), isTrue);
    expect(await cubit.exportCsv(), isTrue);
    files.toPick = sample().encode();
    final picked = await cubit.pickBackup();
    await cubit.restore(picked!, replace: true);
    await cubit.load();
    expect(cubit.state.safetyCopyAt, today);
    expect(files.saved.keys, containsAll(['workout-analyzer-backup-2026-12-12.json', 'workout-analyzer-storico-2026-12-12.csv']));
    await cubit.close();
  });

  testWidgets('senza dati: "Mai fatto" e spiegazione', (tester) async {
    await pumpBackup(tester);
    expect(find.text('Ultimo backup: Mai fatto'), findsOneWidget);
    expect(find.text('Non ci sono ancora dati da salvare.'), findsOneWidget);
  });

  testWidgets('"Crea backup" salva il file e aggiorna la data', (tester) async {
    final (_, files, _, _) = await pumpBackup(tester, plans: [plan()], logs: sample().logs);
    expect(find.text('Tutte le schede e lo storico in un unico file.'), findsOneWidget);
    await tester.tap(find.text('Crea backup'));
    await tester.pumpAndSettle();
    expect(find.text('Backup salvato ✓'), findsOneWidget);
    expect(find.text('Ultimo backup: 12 dic 2026 (oggi)'), findsOneWidget);
    final text = String.fromCharCodes(files.saved['workout-analyzer-backup-2026-12-12.json']!);
    expect(parseBackup(text).logs, hasLength(2));
  });

  testWidgets('annullare il salvataggio non è un errore e non aggiorna la data', (tester) async {
    final (_, files, _, _) = await pumpBackup(tester, plans: [plan()]);
    files.cancelSave = true;
    await tester.tap(find.text('Crea backup'));
    await tester.pumpAndSettle();
    expect(find.byType(SnackBar), findsNothing);
    expect(find.text('Ultimo backup: Mai fatto'), findsOneWidget);
  });

  testWidgets('file non valido: messaggio chiaro e nessuna modifica', (tester) async {
    final (_, files, plans, _) = await pumpBackup(tester, plans: [plan()]);
    files.toPick = 'non è json';
    await tester.tap(find.text('Scegli file…'));
    await tester.pumpAndSettle();
    expect(find.text('Il file è danneggiato o non è un backup di WorkoutAnalyzer.'), findsOneWidget);
    expect(plans.store, hasLength(1));
  });

  testWidgets('anteprima, "Unisci" e ritorno alla home', (tester) async {
    final (_, files, plans, logs) = await pumpBackup(tester, logs: [sample().logs.first]);
    files.toPick = sample().encode();
    await tester.tap(find.text('Scegli file…'));
    await tester.pumpAndSettle();
    expect(find.text('Backup del 12 dic 2026 · app 1.6.0'), findsOneWidget);
    expect(find.text('•  1 scheda'), findsOneWidget);
    expect(find.text('•  2 allenamenti registrati (dal 2 feb 2026 al 10 dic 2026)'), findsOneWidget);
    await tester.tap(find.text('Ripristina'));
    await tester.pumpAndSettle();
    expect(find.text('Ripristinati 1 scheda e 1 allenamento nuovi'), findsOneWidget);
    expect(find.text('HOME'), findsOneWidget);
    expect((plans.store.length, logs.store.length), (1, 2));
  });

  testWidgets('"Sostituisci tutto" chiede conferma, crea la copia di sicurezza e si può annullare', (tester) async {
    final mine = log(DateTime(2026, 12, 1), [(5, 100, null)], id: 'mio');
    final (backup, files, _, logs) = await pumpBackup(tester, plans: [plan(id: 'mia')], logs: [mine]);
    files.toPick = sample().encode();
    await tester.tap(find.text('Scegli file…'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sostituisci tutto'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(FilledButton, 'Sostituisci tutto'));
    await tester.pumpAndSettle();
    expect(find.textContaining('I dati attuali (1 scheda, 1 allenamento) verranno sostituiti.'), findsOneWidget);
    await tester.tap(find.widgetWithText(FilledButton, 'Sostituisci tutto').last);
    await tester.pumpAndSettle();
    expect(find.text('Ripristinati 1 scheda e 2 allenamenti'), findsOneWidget);
    expect(logs.store.keys, isNot(contains('mio')));
    expect(parseBackup(files.safety!).logs.single.id, 'mio');

    // Dalla pagina si torna indietro con la copia di sicurezza.
    expect(backup.state.safetyCopyAt, today);
    await backup.restoreSafetyCopy();
    expect(logs.store.keys, ['mio']);
  });

  testWidgets('un backup arrivato da "Importa Piano" apre subito l\'anteprima', (tester) async {
    await pumpBackup(tester);
    final context = tester.element(find.byType(BackupPage));
    GoRouter.of(context).go('/');
    await tester.pumpAndSettle();
    GoRouter.of(tester.element(find.text('HOME'))).push('/backup', extra: sample().encode());
    await tester.pumpAndSettle();
    expect(find.text('Come vuoi ripristinarlo?'), findsOneWidget);
  });

  testWidgets('promemoria sulla home: compare e si chiude', (tester) async {
    final many = [for (var i = 1; i <= 10; i++) log(DateTime(2026, 11, i), [(5, 50, null)], id: 'l$i')];
    final (backup, _, _, _) = await pumpBackup(tester, logs: many, startAt: '/');
    expect(find.text('Non hai ancora fatto un backup dei tuoi allenamenti.'), findsOneWidget);
    await tester.tap(find.byTooltip('Chiudi'));
    await tester.pumpAndSettle();
    expect(find.textContaining('backup'), findsNothing);
    expect(backup.state.reminderDismissedAt, today);
  });
}
