import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/core/theme/app_theme.dart';
import 'package:workout_analyzer/features/update/data/update_service.dart';
import 'package:workout_analyzer/features/update/domain/app_release.dart';
import 'package:workout_analyzer/features/update/presentation/update_cubit.dart';
import 'package:workout_analyzer/features/update/presentation/update_page.dart';

Map<String, dynamic> releaseJson({String tag = 'v1.3.0-build112', bool withApk = true}) => {
      'tag_name': tag,
      'body': '## Novità\n\n- feature: aggiornamenti dall’app\n- fix(ui): etichette al singolare\n\n---\nInstalla l’APK qui sotto.\nCommit abc1234\n',
      'assets': [
        if (withApk)
          {
            'name': 'WorkoutAnalyzer-1.3.0-build112.apk',
            'size': 20 * 1024 * 1024,
            'browser_download_url': 'https://example.invalid/app.apk',
          },
      ],
    };

class FakeUpdateService implements UpdateService {
  AppVersion current;
  AppRelease? latest;
  bool failCheck = false;
  bool failDownload = false;
  final installed = <String>[];
  int downloads = 0;

  FakeUpdateService({this.current = const AppVersion('1.2.0', 105), this.latest});

  @override
  Future<AppVersion> currentVersion() async => current;

  @override
  Future<AppRelease?> fetchLatest() async {
    if (failCheck) throw Exception('offline');
    return latest;
  }

  @override
  Future<String> download(AppRelease release, void Function(double) onProgress) async {
    downloads++;
    if (failDownload) throw Exception('rete');
    onProgress(0.5);
    onProgress(1);
    return '/cache/updates/app.apk';
  }

  @override
  Future<void> install(String apkPath) async => installed.add(apkPath);
}

void main() {
  group('parseRelease', () {
    test('legge versione, build, novità e APK', () {
      final r = parseRelease(releaseJson())!;
      expect(r.version, '1.3.0');
      expect(r.build, 112);
      expect(r.changes, ['Aggiornamenti dall’app', 'Etichette al singolare']);
      expect(r.apkUrl, 'https://example.invalid/app.apk');
      expect(r.apkSize, 20 * 1024 * 1024);
      expect(r.isNewerThan(const AppVersion('1.2.0', 105)), isTrue);
      expect(r.isNewerThan(const AppVersion('1.3.0', 112)), isFalse);
    });

    test('ignora tag sconosciuti e release senza APK', () {
      expect(parseRelease(releaseJson(tag: 'nightly')), isNull);
      expect(parseRelease(releaseJson(withApk: false)), isNull);
    });
  });

  group('UpdateCubit', () {
    test('trova la nuova versione e la installa', () async {
      final service = FakeUpdateService(latest: parseRelease(releaseJson()));
      final cubit = UpdateCubit(service: service);
      await cubit.check(silent: true);
      expect(cubit.state.status, UpdateStatus.available);
      expect(cubit.state.showBanner, isTrue);

      cubit.dismissBanner();
      expect(cubit.state.showBanner, isFalse);
      expect(cubit.state.hasUpdate, isTrue);

      await cubit.downloadAndInstall();
      expect(cubit.state.status, UpdateStatus.readyToInstall);
      expect(service.installed, ['/cache/updates/app.apk']);

      // Se l'installazione è stata annullata, "Installa" non riscarica.
      await cubit.downloadAndInstall();
      expect(service.downloads, 1);
      expect(service.installed.length, 2);
    });

    test('nessun avviso se la versione installata è già l’ultima', () async {
      final service = FakeUpdateService(current: const AppVersion('1.3.0', 112), latest: parseRelease(releaseJson()));
      final cubit = UpdateCubit(service: service);
      await cubit.check(silent: true);
      expect(cubit.state.status, UpdateStatus.upToDate);
      expect(cubit.state.showBanner, isFalse);
    });

    test('offline: all’avvio nessun errore, dalla pagina sì', () async {
      final service = FakeUpdateService()..failCheck = true;
      final cubit = UpdateCubit(service: service);
      await cubit.check(silent: true);
      expect(cubit.state.status, UpdateStatus.idle);
      expect(cubit.state.error, isNull);

      await cubit.check();
      expect(cubit.state.status, UpdateStatus.error);
      expect(cubit.state.error, isNotNull);
    });

    test('download fallito: si può riprovare', () async {
      final service = FakeUpdateService(latest: parseRelease(releaseJson()))..failDownload = true;
      final cubit = UpdateCubit(service: service);
      await cubit.check();
      await cubit.downloadAndInstall();
      expect(cubit.state.status, UpdateStatus.available);
      expect(cubit.state.error, contains('Download non riuscito'));
      expect(service.installed, isEmpty);
    });
  });

  testWidgets('la pagina mostra novità e pulsante per aggiornare', (tester) async {
    final service = FakeUpdateService(latest: parseRelease(releaseJson()));
    final cubit = UpdateCubit(service: service);
    await tester.pumpWidget(BlocProvider.value(
      value: cubit,
      child: MaterialApp(theme: AppTheme.lightTheme, home: const UpdatePage()),
    ));
    await tester.pumpAndSettle();

    expect(find.text('1.2.0 (build 105)'), findsOneWidget);
    expect(find.text('Nuova versione 1.3.0 (build 112)'), findsOneWidget);
    expect(find.text('Etichette al singolare'), findsOneWidget);

    await tester.tap(find.text('Scarica e installa (20.0 MB)'));
    await tester.pumpAndSettle();
    expect(service.installed, hasLength(1));
    expect(find.text('Installa'), findsOneWidget);
  });
}
