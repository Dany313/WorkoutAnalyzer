import 'dart:convert';
import 'dart:isolate';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../data/backup_files.dart';
import '../data/backup_store.dart';
import '../domain/backup_data.dart';
import '../domain/csv_export.dart';

enum BackupAction { none, save, share, csv, read, restore }

class BackupState {
  final bool loaded;
  final DateTime? lastBackupAt;
  final DateTime? reminderDismissedAt;

  /// Data della copia di sicurezza creata prima dell'ultimo "Sostituisci tutto".
  final DateTime? safetyCopyAt;
  final BackupAction busy;

  const BackupState({
    this.loaded = false,
    this.lastBackupAt,
    this.reminderDismissedAt,
    this.safetyCopyAt,
    this.busy = BackupAction.none,
  });

  BackupState copyWith({
    DateTime? lastBackupAt,
    DateTime? reminderDismissedAt,
    DateTime? safetyCopyAt,
    BackupAction? busy,
  }) =>
      BackupState(
        loaded: true,
        lastBackupAt: lastBackupAt ?? this.lastBackupAt,
        reminderDismissedAt: reminderDismissedAt ?? this.reminderDismissedAt,
        safetyCopyAt: safetyCopyAt ?? this.safetyCopyAt,
        busy: busy ?? this.busy,
      );
}

/// Errore mostrato all'utente con un testo comprensibile (mai lo stack trace).
class BackupFailure implements Exception {
  final String message;
  const BackupFailure(this.message);
  @override
  String toString() => message;
}

/// Funzione di primo livello: la closure inviata all'isolate contiene solo
/// [work] e [arg], non il cubit (che non si può inviare).
Future<T> _runHeavy<A, T>(bool isolate, T Function(A) work, A arg) =>
    isolate ? Isolate.run(() => work(arg)) : Future.value(work(arg));

String _encode(BackupData data) => data.encode();
String _csv(BackupData data) => buildCsv(data.plans, data.logs);

class BackupCubit extends Cubit<BackupState> {
  final BackupStore store;
  final BackupFiles files;
  final Future<String> Function() appVersion;
  final DateTime Function() clock;

  /// I test lo disattivano: in [testWidgets] gli isolate non avanzano.
  final bool useIsolates;

  static const lastBackupKey = 'last_backup_at';
  static const reminderDismissedKey = 'backup_reminder_dismissed_at';

  BackupCubit({
    required this.store,
    required this.files,
    required this.appVersion,
    DateTime Function()? clock,
    this.useIsolates = true,
  })  : clock = clock ?? DateTime.now,
        super(const BackupState());

  /// Lavoro pesante (JSON, CSV) fuori dal thread dell'interfaccia.
  Future<T> _heavy<A, T>(T Function(A) work, A arg) => _runHeavy(useIsolates, work, arg);

  Future<void> load() async {
    final last = await store.getSetting(lastBackupKey);
    final dismissed = await store.getSetting(reminderDismissedKey);
    DateTime? safetyAt;
    try {
      final safety = await files.readSafetyCopy();
      if (safety != null) safetyAt = (await _heavy(parseBackup, safety)).createdAt;
    } catch (_) {
      // Copia di sicurezza illeggibile: semplicemente non la si propone.
    }
    emit(BackupState(
      loaded: true,
      lastBackupAt: last == null ? null : DateTime.tryParse(last),
      reminderDismissedAt: dismissed == null ? null : DateTime.tryParse(dismissed),
      safetyCopyAt: safetyAt,
    ));
  }

  Future<BackupData> _snapshot() async => store.snapshot(appVersion: await appVersion(), now: clock());

  Future<void> _markBackedUp() async {
    final now = clock();
    await store.setSetting(lastBackupKey, now.toIso8601String());
    emit(state.copyWith(lastBackupAt: now, busy: BackupAction.none));
  }

  Future<T> _run<T>(BackupAction action, Future<T> Function() work) async {
    if (state.busy != BackupAction.none) throw const BackupFailure('Operazione già in corso');
    emit(state.copyWith(busy: action));
    try {
      return await work();
    } finally {
      if (state.busy == action) emit(state.copyWith(busy: BackupAction.none));
    }
  }

  /// "Crea backup": vero se il file è stato salvato, falso se si annulla.
  Future<bool> saveBackup() => _run(BackupAction.save, () async {
        final data = await _snapshot();
        final text = await _heavy(_encode, data);
        final bool saved;
        try {
          saved = await files.saveAs(backupFileName(clock()), utf8.encode(text));
        } catch (_) {
          throw const BackupFailure('Impossibile salvare il file in questa posizione, prova un\'altra cartella.');
        }
        if (saved) await _markBackedUp();
        return saved;
      });

  /// "Invia a…": apre il pannello di condivisione.
  Future<void> shareBackup() => _run(BackupAction.share, () async {
        final data = await _snapshot();
        final text = await _heavy(_encode, data);
        try {
          await files.share(backupFileName(clock()), utf8.encode(text), 'application/json');
        } catch (_) {
          throw const BackupFailure('Impossibile aprire la condivisione. Riprova.');
        }
        await _markBackedUp();
      });

  /// "Esporta CSV": vero se il file è stato salvato.
  Future<bool> exportCsv() => _run(BackupAction.csv, () async {
        final data = await _snapshot();
        final csv = await _heavy(_csv, data);
        try {
          return await files.saveAs(csvFileName(clock()), utf8.encode(csv));
        } catch (_) {
          throw const BackupFailure('Impossibile salvare il file in questa posizione, prova un\'altra cartella.');
        }
      });

  /// Fa scegliere un file e lo valida tutto. Null se si annulla;
  /// [BackupFormatException] se il file non è un backup valido.
  Future<BackupData?> pickBackup() => _run(BackupAction.read, () async {
        final String? text;
        try {
          text = await files.pickText();
        } catch (_) {
          throw const BackupFailure('Impossibile leggere il file. Riprova.');
        }
        if (text == null) return null;
        return _heavy(parseBackup, text);
      });

  /// Valida un backup già letto (es. arrivato dal dialog "Importa Piano").
  Future<BackupData> parseText(String text) => _heavy(parseBackup, text);

  /// Dati attuali: servono all'anteprima di "Sostituisci tutto".
  Future<BackupData> current() => _snapshot();

  Future<RestoreResult> restore(BackupData data, {required bool replace}) => _run(BackupAction.restore, () async {
        if (!replace) return store.merge(data);
        // Prima di cancellare qualcosa si salva sempre una copia dei dati attuali.
        final current = await _snapshot();
        await files.writeSafetyCopy(await _heavy(_encode, current));
        final result = await store.replaceAll(data);
        emit(state.copyWith(safetyCopyAt: current.createdAt));
        return result;
      });

  /// "Ripristina questa copia": annulla l'ultimo "Sostituisci tutto".
  Future<RestoreResult> restoreSafetyCopy() async {
    final text = await files.readSafetyCopy();
    if (text == null) throw const BackupFailure('La copia di sicurezza non è più disponibile.');
    final data = await _heavy(parseBackup, text);
    return restore(data, replace: true);
  }

  Future<void> dismissReminder() async {
    final now = clock();
    await store.setSetting(reminderDismissedKey, now.toIso8601String());
    emit(state.copyWith(reminderDismissedAt: now));
  }
}
