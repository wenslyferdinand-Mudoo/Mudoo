import 'package:flutter_test/flutter_test.dart';
import 'package:mudoo/features/lyrics/lyrics_repository.dart';

void main() {
  test('parseLrc should correctly parse LRC content', () {
    const content = '''
[00:15.00] Lanmou nou sé yon flanm ki pé brilé
[00:30.50] San nou pa ka kontrann li
''';
    final lines = parseLrc(content, 1);
    expect(lines.length, 2);
    expect(lines[0].timestampMs, 15000);
    expect(lines[0].text, 'Lanmou nou sé yon flanm ki pé brilé');
    expect(lines[1].timestampMs, 30500);
    expect(lines[1].text, 'San nou pa ka kontrann li');
  });

  test('parseLrc should handle invalid lines gracefully', () {
    const content = '''
[invalid] line
[00:10.00] Valid line
''';
    final lines = parseLrc(content, 2);
    expect(lines.length, 1);
    expect(lines[0].text, 'Valid line');
  });
}
