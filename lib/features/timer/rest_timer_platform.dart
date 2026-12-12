import 'package:flutter/services.dart';

/// Parte nativa del timer: notifica programmata, permesso e avviso in app.
abstract class RestTimerPlatform {
  Future<void> requestPermission();
  Future<void> schedule(int id, DateTime at, String exerciseName);
  Future<void> cancel(int id);

  /// Vibrazione e suono quando il recupero finisce con l'app aperta.
  Future<void> alert();
}

class AndroidRestTimerPlatform implements RestTimerPlatform {
  static const _channel = MethodChannel('workout_analyzer/timer');

  Future<void> _call(String method, [Map<String, Object?>? args]) async {
    try {
      await _channel.invokeMethod(method, args);
    } on MissingPluginException {
      // Piattaforma senza parte nativa (es. desktop): il timer funziona lo stesso.
    } on PlatformException {
      // Un avviso non riuscito non deve fermare il timer.
    }
  }

  @override
  Future<void> requestPermission() => _call('requestPermission');

  @override
  Future<void> schedule(int id, DateTime at, String exerciseName) =>
      _call('schedule', {'id': id, 'at': at.millisecondsSinceEpoch, 'name': exerciseName});

  @override
  Future<void> cancel(int id) => _call('cancel', {'id': id});

  @override
  Future<void> alert() => _call('alert');
}

/// Id numerico stabile per l'allarme di un esercizio (FNV-1a a 31 bit).
int alarmIdFor(String exerciseId) {
  var hash = 0x811c9dc5;
  for (final unit in exerciseId.codeUnits) {
    hash ^= unit;
    hash = (hash * 0x01000193) & 0xffffffff;
  }
  return hash & 0x7fffffff;
}
