import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokemon/domain/repositories/pokemon_detail_repository.dart';
import 'package:pokedex/features/pokemon/domain/usecases/get_pokemon_detail.dart';

class _MockRepository extends Mock implements PokemonDetailRepository {}

const _pikachu = PokemonDetail(
  id: 25,
  name: 'pikachu',
  spriteUrl: null,
  heightInDecimeters: 4,
  weightInHectograms: 60,
  types: ['electric'],
  abilities: [],
  stats: [],
);

void main() {
  late _MockRepository repository;
  late GetPokemonDetail getPokemonDetail;

  setUp(() {
    repository = _MockRepository();
    getPokemonDetail = GetPokemonDetail(repository: repository);
  });

  group('GetPokemonDetail', () {
    test('passes the id to the repository', () {
      when(
        () => repository.getPokemonDetail(any()),
      ).thenAnswer((_) => Stream.value(_pikachu));

      getPokemonDetail(25);

      verify(() => repository.getPokemonDetail(25)).called(1);
    });

    test('gives every detail from the repository', () {
      when(
        () => repository.getPokemonDetail(25),
      ).thenAnswer((_) => Stream.fromIterable([_pikachu, _pikachu]));

      expect(
        getPokemonDetail(25),
        emitsInOrder([_pikachu, _pikachu, emitsDone]),
      );
    });

    test('lets the Failure through', () {
      when(
        () => repository.getPokemonDetail(25),
      ).thenAnswer((_) => Stream.error(const NotFoundFailure()));

      expect(getPokemonDetail(25), emitsError(const NotFoundFailure()));
    });
  });
}
