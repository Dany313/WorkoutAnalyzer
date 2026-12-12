import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

/// Accesso ai file del telefono usato dal backup.
abstract class BackupFiles {
  /// Apre "Salva come" con il nome già compilato. Falso se l'utente annulla.
  Future<bool> saveAs(String fileName, Uint8List bytes);

  /// Apre il pannello di condivisione di Android con il file allegato.
  Future<void> share(String fileName, Uint8List bytes, String mimeType);

  /// Fa scegliere un file e ne restituisce il testo; null se si annulla.
  Future<String?> pickText();

  /// Copia di sicurezza creata prima di "Sostituisci tutto" (una sola).
  Future<void> writeSafetyCopy(String text);
  Future<String?> readSafetyCopy();
}

class DeviceBackupFiles implements BackupFiles {
  static const _channel = MethodChannel('workout_analyzer/files');
  static const _safetyName = 'safety-backup.json';

  @override
  Future<bool> saveAs(String fileName, Uint8List bytes) async {
    final path = await FilePicker.saveFile(fileName: fileName, bytes: bytes);
    return path != null;
  }

  @override
  Future<void> share(String fileName, Uint8List bytes, String mimeType) async {
    final dir = Directory(p.join((await getTemporaryDirectory()).path, 'backups'));
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File(p.join(dir.path, fileName));
    await file.writeAsBytes(bytes, flush: true);
    await _channel.invokeMethod('share', {'path': file.path, 'mimeType': mimeType});
  }

  @override
  Future<String?> pickText() async {
    final result = await FilePicker.pickFiles(type: FileType.any, withData: true);
    final file = result?.files.singleOrNull;
    if (file == null) return null;
    final bytes = file.bytes ?? (file.path == null ? null : await File(file.path!).readAsBytes());
    if (bytes == null) return null;
    return utf8.decode(bytes, allowMalformed: true);
  }

  Future<File> get _safetyFile async => File(p.join((await getApplicationDocumentsDirectory()).path, _safetyName));

  @override
  Future<void> writeSafetyCopy(String text) async => (await _safetyFile).writeAsString(text, flush: true);

  @override
  Future<String?> readSafetyCopy() async {
    final file = await _safetyFile;
    return await file.exists() ? file.readAsString() : null;
  }
}
