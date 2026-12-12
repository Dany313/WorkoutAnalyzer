import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'features/library/domain/catalog.dart';
import 'features/library/presentation/library_cubit.dart';
import 'features/training/presentation/training_cubit.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'core/di/injection_container.dart' as di;
import 'core/routes/app_router.dart';
import 'features/workout/presentation/bloc/workout_cubit.dart';
import 'features/workout/presentation/bloc/workout_log_cubit.dart';
import 'core/theme/app_theme.dart';
import 'features/timer/rest_timer_cubit.dart';
import 'features/timer/rest_timer_platform.dart';
import 'features/timer/rest_timer_widgets.dart';
import 'features/update/data/update_service.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'core/database/database_helper.dart';
import 'features/backup/data/backup_files.dart';
import 'features/backup/data/backup_store.dart';
import 'features/backup/presentation/backup_cubit.dart';
import 'features/update/presentation/update_cubit.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await di.init();
  // Libreria esercizi: novità del catalogo e collegamento dei dati esistenti,
  // prima di leggere schede e storico.
  final library = di.sl<LibraryCubit>();
  await library.start(() async => parseCatalog(await rootBundle.loadString('assets/exercises_it.json')));
  runApp(MyApp(library: library));
}

class MyApp extends StatelessWidget {
  final LibraryCubit library;
  const MyApp({super.key, required this.library});

  @override
  Widget build(BuildContext context) {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => di.sl<WorkoutCubit>()..loadPlans()),
        BlocProvider(create: (_) => di.sl<WorkoutLogCubit>()..load()),
        BlocProvider.value(value: library),
        // Allenamento in corso (FR-05): la barra in cima lo mostra in ogni pagina.
        BlocProvider(create: (_) => di.sl<TrainingCubit>()..load()),
        // All'avvio controlla in silenzio se su GitHub c'è una versione più nuova.
        BlocProvider(create: (_) => UpdateCubit(service: GitHubUpdateService())..check(silent: true)),
        // Backup: data dell'ultimo backup per il promemoria sulla home.
        BlocProvider(
          create: (_) => BackupCubit(
            store: BackupStore(dbHelper: di.sl<DatabaseHelper>()),
            files: DeviceBackupFiles(),
            appVersion: () async => (await PackageInfo.fromPlatform()).version,
          )..load(),
        ),
        // Timer di recupero: vivono qui, così restano attivi cambiando pagina.
        BlocProvider(create: (_) => RestTimerCubit(platform: AndroidRestTimerPlatform())),
      ],
      child: MaterialApp.router(
        title: 'Workout Analyzer',
        locale: const Locale('it'),
        supportedLocales: const [Locale('it')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        routerConfig: appRouter,
        // Barra dei timer attivi in fondo a tutte le pagine.
        builder: (context, child) => RestTimerBarHost(child: child ?? const SizedBox.shrink()),
      ),
    );
  }
}
