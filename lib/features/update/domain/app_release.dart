/// Versione dell'app installata.
class AppVersion {
  final String name;
  final int build;

  const AppVersion(this.name, this.build);

  @override
  String toString() => '$name (build $build)';
}

/// Una release pubblicata su GitHub con il suo APK.
class AppRelease {
  final String version;
  final int build;

  /// Novità, una per riga.
  final List<String> changes;
  final String apkUrl;
  final int apkSize;

  const AppRelease({
    required this.version,
    required this.build,
    required this.changes,
    required this.apkUrl,
    required this.apkSize,
  });

  bool isNewerThan(AppVersion current) => build > current.build;

  @override
  String toString() => '$version (build $build)';
}

/// Tag creati dalla CI: "v1.2.0-build105".
final _tagPattern = RegExp(r'^v?(\d+(?:\.\d+)*)-build(\d+)$');

/// Prefissi dei messaggi di commit da togliere nelle novità ("feature: ", "fix(ui): "...).
final _commitPrefix = RegExp(r'^(feature|feat|fix|chore|refactor|docs|test|style|perf)(\([^)]*\))?:\s*', caseSensitive: false);

/// Legge la risposta di `GET /repos/{owner}/{repo}/releases/latest`.
/// Restituisce null se la release non ha un tag riconosciuto o un APK.
AppRelease? parseRelease(Map<String, dynamic> json) {
  final match = _tagPattern.firstMatch((json['tag_name'] as String? ?? '').trim());
  if (match == null) return null;

  final assets = (json['assets'] as List? ?? const []).whereType<Map<String, dynamic>>();
  final apk = assets.where((a) => (a['name'] as String? ?? '').toLowerCase().endsWith('.apk')).firstOrNull;
  final url = apk?['browser_download_url'] as String?;
  if (url == null) return null;

  return AppRelease(
    version: match[1]!,
    build: int.parse(match[2]!),
    changes: parseChanges(json['body'] as String? ?? ''),
    apkUrl: url,
    apkSize: (apk!['size'] as num?)?.toInt() ?? 0,
  );
}

/// Estrae l'elenco puntato delle novità dalle note di rilascio
/// (fino alla riga "---"), togliendo i prefissi tecnici dei commit.
List<String> parseChanges(String body) {
  final changes = <String>[];
  for (final raw in body.split('\n')) {
    final line = raw.trim();
    if (line == '---') break;
    if (!line.startsWith('- ')) continue;
    var text = line.substring(2).replaceFirst(_commitPrefix, '').trim();
    if (text.isEmpty) continue;
    text = text[0].toUpperCase() + text.substring(1);
    changes.add(text);
  }
  return changes;
}
