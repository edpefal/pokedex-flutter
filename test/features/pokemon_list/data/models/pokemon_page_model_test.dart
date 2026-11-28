import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_list/data/models/pokemon_page_model.dart';

void main() {
  const nextUrl = 'https://pokeapi.co/api/v2/pokemon?offset=20&limit=20';
  const bulbasaur = {
    'name': 'bulbasaur',
    'url': 'https://pokeapi.co/api/v2/pokemon/1/',
  };

  PokemonPageModel pageWith({String? next, List<Object> results = const []}) {
    return PokemonPageModel.fromJson({'next': next, 'results': results});
  }

  group('PokemonPageModel', () {
    test('converts its results to entities', () {
      final page = pageWith(next: nextUrl, results: [bulbasaur]).toEntity();

      expect(page.items.single.id, 1);
      expect(page.items.single.name, 'bulbasaur');
    });

    test('has more pages when next is present', () {
      final page = pageWith(next: nextUrl, results: [bulbasaur]).toEntity();

      expect(page.hasMore, isTrue);
    });

    test('has no more pages when next is null', () {
      final page = pageWith(results: [bulbasaur]).toEntity();

      expect(page.hasMore, isFalse);
    });

    test('has no more pages when results is empty', () {
      final page = pageWith(next: nextUrl).toEntity();

      expect(page.hasMore, isFalse);
    });

    test('throws TypeError when results is missing', () {
      expect(
        () => PokemonPageModel.fromJson({'next': nextUrl}),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
