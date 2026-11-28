import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_list/data/models/pokemon_summary_model.dart';
import 'package:pokedex/features/pokemon_list/domain/entities/pokemon_summary.dart';

void main() {
  PokemonSummaryModel fromUrl(String url) {
    return PokemonSummaryModel.fromJson({'name': 'pikachu', 'url': url});
  }

  group('PokemonSummaryModel', () {
    test('takes the id from the resource URL', () {
      expect(fromUrl('https://pokeapi.co/api/v2/pokemon/25/').id, 25);
      expect(fromUrl('https://pokeapi.co/api/v2/pokemon/10001/').id, 10001);
    });

    test('takes the id from a URL without a trailing slash', () {
      expect(fromUrl('https://pokeapi.co/api/v2/pokemon/25').id, 25);
    });

    test('builds the pixel sprite URL from the id', () {
      final entity = fromUrl(
        'https://pokeapi.co/api/v2/pokemon/25/',
      ).toEntity();

      expect(
        entity,
        const PokemonSummary(
          id: 25,
          name: 'pikachu',
          spriteUrl:
              'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon/25.png',
        ),
      );
    });

    test('throws FormatException when the id is not a number', () {
      expect(
        () => fromUrl('https://pokeapi.co/api/v2/pokemon/pikachu/'),
        throwsFormatException,
      );
    });

    test('throws FormatException when the URL has no path', () {
      expect(() => fromUrl(''), throwsFormatException);
    });

    test('throws TypeError when a field is missing', () {
      expect(
        () => PokemonSummaryModel.fromJson({'name': 'pikachu'}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
