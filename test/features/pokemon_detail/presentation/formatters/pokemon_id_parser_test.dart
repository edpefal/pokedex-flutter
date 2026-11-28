import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_detail/presentation/formatters/pokemon_id_parser.dart';

void main() {
  group('parsePokemonId', () {
    test('reads a positive number', () {
      expect(parsePokemonId('25'), 25);
      expect(parsePokemonId('10001'), 10001);
    });

    test('ignores leading zeros', () {
      expect(parsePokemonId('007'), 7);
    });

    for (final value in [
      null,
      '',
      'abc',
      'pikachu',
      '25abc',
      '0',
      '000',
      '-1',
      '+5',
      '0x1A',
      '2.5',
      '1e3',
      ' 25',
      '25 ',
      '25\n',
      '99999999999999999999',
    ]) {
      test('rejects ${value == null ? 'null' : '"$value"'}', () {
        expect(parsePokemonId(value), isNull);
      });
    }
  });
}
