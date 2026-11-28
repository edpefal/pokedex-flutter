import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_shared/presentation/formatters/pokemon_formatters.dart';

void main() {
  group('formatPokemonNumber', () {
    test('pads the number to 4 digits', () {
      expect(formatPokemonNumber(1), '#0001');
      expect(formatPokemonNumber(25), '#0025');
    });

    test('keeps a number with 4 digits or more', () {
      expect(formatPokemonNumber(1025), '#1025');
      expect(formatPokemonNumber(10001), '#10001');
    });
  });

  group('formatPokemonName', () {
    test('capitalizes a single word', () {
      expect(formatPokemonName('bulbasaur'), 'Bulbasaur');
    });

    test('turns hyphens into spaces and capitalizes each word', () {
      expect(formatPokemonName('mr-mime'), 'Mr Mime');
      expect(formatPokemonName('deoxys-attack'), 'Deoxys Attack');
    });

    test('ignores empty segments', () {
      expect(formatPokemonName(''), '');
      expect(formatPokemonName('mr--mime-'), 'Mr Mime');
    });
  });
}
