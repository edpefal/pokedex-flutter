import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon_list/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/domain/repositories/pokemon_repository.dart';
import 'package:pokedex/features/pokemon_list/domain/usecases/get_pokemon_page.dart';

class _MockPokemonRepository extends Mock implements PokemonRepository {}

void main() {
  const page = PokemonPage(items: [], hasMore: false);

  late _MockPokemonRepository repository;
  late GetPokemonPage getPokemonPage;

  setUp(() {
    repository = _MockPokemonRepository();
    getPokemonPage = GetPokemonPage(repository: repository);
  });

  void repositoryReturnsPage() {
    when(
      () => repository.getPokemonPage(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => page);
  }

  group('GetPokemonPage', () {
    test('passes offset and limit to the repository', () async {
      repositoryReturnsPage();

      await getPokemonPage(offset: 40, limit: 10);

      verify(() => repository.getPokemonPage(offset: 40, limit: 10)).called(1);
      verifyNoMoreInteractions(repository);
    });

    test('asks for 20 items by default', () async {
      repositoryReturnsPage();

      await getPokemonPage(offset: 0);

      verify(() => repository.getPokemonPage(offset: 0, limit: 20)).called(1);
    });

    test('returns the page from the repository', () async {
      repositoryReturnsPage();

      expect(await getPokemonPage(offset: 0), same(page));
    });

    test('lets the Failure through', () {
      when(
        () => repository.getPokemonPage(offset: 0, limit: 20),
      ).thenAnswer((_) async => throw const NetworkFailure());

      expect(getPokemonPage(offset: 0), throwsA(const NetworkFailure()));
    });
  });
}
