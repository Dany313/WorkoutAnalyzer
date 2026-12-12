import 'package:flutter_test/flutter_test.dart';
import 'package:workout_analyzer/features/library/domain/notes.dart';

void main() {
  group('normalizeNote', () {
    final cases = <(String?, String?)>[
      (null, null),
      ('', null),
      ('   \n\n  ', null),
      ('  Sedile tacca 4  ', 'Sedile tacca 4'),
      ('Riga 1\n\n\n\nRiga 2', 'Riga 1\n\nRiga 2'),
      ('Riga 1   \n  Riga 2', 'Riga 1\n  Riga 2'),
      ('a\r\nb', 'a\nb'),
    ];
    for (final (input, expected) in cases) {
      test('${input?.replaceAll('\n', r'\n')} → $expected', () => expect(normalizeNote(input), expected));
    }
    test('massimo 500 caratteri', () => expect(normalizeNote('x' * 600)!.length, noteMaxLength));
  });

  group('Rendi fissa', () {
    test('senza nota fissa diventa la nota', () => expect(appendToNote(null, ' spalla fastidiosa '), 'spalla fastidiosa'));
    test('in coda su una nuova riga', () => expect(appendToNote('Sedile 4', 'spalla fastidiosa'), 'Sedile 4\nspalla fastidiosa'));
    test('nessun doppione', () => expect(appendToNote('Sedile 4\nSpalla  fastidiosa', 'spalla fastidiosa'), 'Sedile 4\nSpalla  fastidiosa'));
  });

  group("nota dell'ultima volta", () {
    test('si mostra se non è già nella nota fissa', () {
      expect(noteContains(null, 'spalla fastidiosa'), isFalse);
      expect(noteContains('Sedile 4', 'spalla fastidiosa'), isFalse);
      expect(noteContains('Sedile 4. Spalla fastidiosa!', 'spalla fastidiosa'), isTrue);
    });
    test('note vuote non si mostrano', () {
      expect(noteContains(null, '  '), isTrue);
      expect(noteContains(null, null), isTrue);
    });
  });

  test('prima riga', () => expect(firstLine('\nSedile 4\nPresa larga'), 'Sedile 4'));
}
