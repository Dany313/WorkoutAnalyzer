/// Note fisse degli esercizi (FR-06): funzioni pure.
library;

const noteMaxLength = 500;

/// Il contatore compare solo oltre questa lunghezza.
const noteCounterFrom = 400;

/// Spazi iniziali e finali rimossi, spazi a fine riga tolti, righe vuote
/// multiple compresse in una. Testo vuoto → nessuna nota (null).
String? normalizeNote(String? text) {
  if (text == null) return null;
  final lines = text.replaceAll('\r\n', '\n').split('\n').map((l) => l.trimRight()).toList();
  final out = <String>[];
  for (final l in lines) {
    if (l.trim().isEmpty && (out.isEmpty || out.last.isEmpty)) continue;
    out.add(l.trim().isEmpty ? '' : l);
  }
  final result = out.join('\n').trim();
  if (result.isEmpty) return null;
  return result.length > noteMaxLength ? result.substring(0, noteMaxLength).trimRight() : result;
}

String _key(String s) => s.toLowerCase().replaceAll(RegExp(r'\s+'), ' ').trim();

/// La nota della seduta è già nella nota fissa? (Evita di riproporla.)
bool noteContains(String? fixed, String? text) {
  final t = normalizeNote(text);
  if (t == null) return true;
  final f = normalizeNote(fixed);
  return f != null && _key(f).contains(_key(t));
}

/// "Rendi fissa": aggiunge in coda su una nuova riga, senza doppioni.
String appendToNote(String? fixed, String text) {
  final f = normalizeNote(fixed);
  final t = normalizeNote(text);
  if (t == null) return f ?? '';
  if (f == null) return t;
  if (noteContains(f, t)) return f;
  return normalizeNote('$f\n$t')!;
}

/// Prima riga della nota, per la lista della seduta.
String firstLine(String note) => note.split('\n').firstWhere((l) => l.trim().isNotEmpty, orElse: () => '').trim();
