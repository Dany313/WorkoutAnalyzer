import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import '../domain/app_release.dart';

/// Controllo, download e installazione degli aggiornamenti.
abstract class UpdateService {
  Future<AppVersion> currentVersion();

  /// Ultima release pubblicata, o null se non ce n'è una valida.
  Future<AppRelease?> fetchLatest();

  /// Scarica l'APK e restituisce il percorso del file.
  Future<String> download(AppRelease release, void Function(double progress) onProgress);

  /// Apre l'installatore di Android.
  Future<void> install(String apkPath);
}

/// Legge le release pubbliche del repository su GitHub.
class GitHubUpdateService implements UpdateService {
  static const repo = 'Dany313/WorkoutAnalyzer';
  static const _channel = MethodChannel('workout_analyzer/update');
  static const _timeout = Duration(seconds: 15);

  @override
  Future<AppVersion> currentVersion() async {
    final info = await PackageInfo.fromPlatform();
    return AppVersion(info.version, int.tryParse(info.buildNumber) ?? 0);
  }

  @override
  Future<AppRelease?> fetchLatest() async {
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(Uri.parse('https://api.github.com/repos/$repo/releases/latest'));
      request.headers
        ..set(HttpHeaders.acceptHeader, 'application/vnd.github+json')
        ..set(HttpHeaders.userAgentHeader, 'WorkoutAnalyzer-app');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode == 404) return null; // nessuna release
      if (response.statusCode != 200) {
        throw HttpException('GitHub ha risposto ${response.statusCode}');
      }
      final body = await response.transform(utf8.decoder).join().timeout(_timeout);
      return parseRelease(jsonDecode(body) as Map<String, dynamic>);
    } finally {
      client.close();
    }
  }

  @override
  Future<String> download(AppRelease release, void Function(double progress) onProgress) async {
    final dir = Directory('${(await getTemporaryDirectory()).path}/updates');
    if (await dir.exists()) await dir.delete(recursive: true);
    await dir.create(recursive: true);
    final file = File('${dir.path}/WorkoutAnalyzer-${release.version}-build${release.build}.apk');

    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final request = await client.getUrl(Uri.parse(release.apkUrl));
      request.headers.set(HttpHeaders.userAgentHeader, 'WorkoutAnalyzer-app');
      final response = await request.close().timeout(_timeout);
      if (response.statusCode != 200) {
        throw HttpException('Download non riuscito (${response.statusCode})');
      }
      final total = response.contentLength > 0 ? response.contentLength : release.apkSize;
      final sink = file.openWrite();
      var received = 0;
      try {
        await for (final chunk in response.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          received += chunk.length;
          if (total > 0) onProgress((received / total).clamp(0.0, 1.0));
        }
      } finally {
        await sink.close();
      }
      if (total > 0 && received < total) throw const HttpException('Download interrotto');
      return file.path;
    } finally {
      client.close();
    }
  }

  @override
  Future<void> install(String apkPath) => _channel.invokeMethod('install', {'path': apkPath});
}
