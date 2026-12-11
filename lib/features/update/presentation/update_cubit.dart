import 'package:flutter_bloc/flutter_bloc.dart';
import '../data/update_service.dart';
import '../domain/app_release.dart';

enum UpdateStatus { idle, checking, upToDate, available, downloading, readyToInstall, error }

class UpdateState {
  final UpdateStatus status;
  final AppVersion? current;
  final AppRelease? latest;

  /// Avanzamento del download, da 0 a 1.
  final double progress;
  final String? apkPath;
  final String? error;

  /// L'avviso in home è stato chiuso con "Più tardi" (fino al prossimo avvio).
  final bool bannerDismissed;

  const UpdateState({
    this.status = UpdateStatus.idle,
    this.current,
    this.latest,
    this.progress = 0,
    this.apkPath,
    this.error,
    this.bannerDismissed = false,
  });

  /// C'è una versione più nuova da installare.
  bool get hasUpdate =>
      latest != null &&
      current != null &&
      latest!.isNewerThan(current!) &&
      status != UpdateStatus.checking &&
      status != UpdateStatus.upToDate;

  bool get showBanner => hasUpdate && !bannerDismissed;

  UpdateState copyWith({
    UpdateStatus? status,
    AppVersion? current,
    AppRelease? latest,
    double? progress,
    String? apkPath,
    String? error,
    bool? bannerDismissed,
  }) =>
      UpdateState(
        status: status ?? this.status,
        current: current ?? this.current,
        latest: latest ?? this.latest,
        progress: progress ?? this.progress,
        apkPath: apkPath ?? this.apkPath,
        error: error,
        bannerDismissed: bannerDismissed ?? this.bannerDismissed,
      );
}

class UpdateCubit extends Cubit<UpdateState> {
  final UpdateService service;

  UpdateCubit({required this.service}) : super(const UpdateState());

  /// Controlla se c'è una nuova release. Con [silent] (all'avvio) gli errori
  /// non vengono mostrati: se si è offline semplicemente non compare nulla.
  Future<void> check({bool silent = false}) async {
    if (state.status == UpdateStatus.checking || state.status == UpdateStatus.downloading) return;
    final previous = state;
    emit(state.copyWith(status: UpdateStatus.checking));
    try {
      final current = state.current ?? await service.currentVersion();
      final latest = await service.fetchLatest();
      if (latest == null || !latest.isNewerThan(current)) {
        emit(UpdateState(
          status: UpdateStatus.upToDate,
          current: current,
          latest: latest,
          bannerDismissed: state.bannerDismissed,
        ));
        return;
      }
      // Stessa release già scaricata: resta pronta da installare.
      final sameDownload = previous.status == UpdateStatus.readyToInstall && previous.latest?.build == latest.build;
      emit(state.copyWith(
        status: sameDownload ? UpdateStatus.readyToInstall : UpdateStatus.available,
        current: current,
        latest: latest,
      ));
    } catch (e) {
      emit(silent
          ? previous.copyWith(status: previous.status == UpdateStatus.checking ? UpdateStatus.idle : previous.status)
          : state.copyWith(status: UpdateStatus.error, error: 'Impossibile controllare gli aggiornamenti. Sei connesso a internet?'));
    }
  }

  void dismissBanner() => emit(state.copyWith(bannerDismissed: true, error: state.error));

  /// Scarica l'APK (se non già scaricato) e apre l'installatore.
  Future<void> downloadAndInstall() async {
    final latest = state.latest;
    if (latest == null || state.status == UpdateStatus.downloading) return;

    var path = state.status == UpdateStatus.readyToInstall ? state.apkPath : null;
    if (path == null) {
      emit(state.copyWith(status: UpdateStatus.downloading, progress: 0));
      try {
        path = await service.download(latest, (p) => emit(state.copyWith(progress: p)));
      } catch (e) {
        emit(state.copyWith(status: UpdateStatus.available, error: 'Download non riuscito. Controlla la connessione e riprova.'));
        return;
      }
      emit(state.copyWith(status: UpdateStatus.readyToInstall, apkPath: path, progress: 1));
    }

    try {
      await service.install(path);
    } catch (e) {
      emit(state.copyWith(status: UpdateStatus.readyToInstall, error: 'Non è stato possibile aprire l’installatore.'));
    }
  }
}
