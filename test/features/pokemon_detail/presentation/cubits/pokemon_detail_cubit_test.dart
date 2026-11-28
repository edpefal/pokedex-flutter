import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon_detail/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokemon_detail/domain/usecases/get_pokemon_detail.dart';
import 'package:pokedex/features/pokemon_detail/presentation/cubits/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokemon_detail/presentation/cubits/pokemon_detail_state.dart';

class _MockGetPokemonDetail extends Mock implements GetPokemonDetail {}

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
  late _MockGetPokemonDetail getPokemonDetail;

  setUp(() => getPokemonDetail = _MockGetPokemonDetail());

  PokemonDetailCubit buildCubit() {
    return PokemonDetailCubit(getPokemonDetail: getPokemonDetail);
  }

  void answerWithDetail() {
    when(() => getPokemonDetail(25)).thenAnswer((_) async => _pikachu);
  }

  void answerWithFailure() {
    when(
      () => getPokemonDetail(25),
    ).thenAnswer((_) async => throw const NetworkFailure());
  }

  test('starts loading', () async {
    final cubit = buildCubit();

    expect(cubit.state, const PokemonDetailLoading());

    await cubit.close();
  });

  group('loadDetail', () {
    blocTest<PokemonDetailCubit, PokemonDetailState>(
      'emits the detail',
      setUp: answerWithDetail,
      build: buildCubit,
      act: (cubit) => cubit.loadDetail(25),
      expect: () => const [
        PokemonDetailLoading(),
        PokemonDetailLoaded(_pikachu),
      ],
      verify: (_) => verify(() => getPokemonDetail(25)).called(1),
    );

    blocTest<PokemonDetailCubit, PokemonDetailState>(
      'emits the failure',
      setUp: answerWithFailure,
      build: buildCubit,
      act: (cubit) => cubit.loadDetail(25),
      expect: () => const [
        PokemonDetailLoading(),
        PokemonDetailError(NetworkFailure()),
      ],
    );

    blocTest<PokemonDetailCubit, PokemonDetailState>(
      'can retry after a failure',
      setUp: answerWithFailure,
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadDetail(25);
        answerWithDetail();
        await cubit.loadDetail(25);
      },
      expect: () => const [
        PokemonDetailLoading(),
        PokemonDetailError(NetworkFailure()),
        PokemonDetailLoading(),
        PokemonDetailLoaded(_pikachu),
      ],
    );

    test('ignores a second call while the first one is loading', () async {
      final response = Completer<PokemonDetail>();
      when(() => getPokemonDetail(25)).thenAnswer((_) => response.future);
      final cubit = buildCubit();

      final first = cubit.loadDetail(25);
      final second = cubit.loadDetail(25);
      response.complete(_pikachu);
      await Future.wait([first, second]);

      verify(() => getPokemonDetail(25)).called(1);
      await cubit.close();
    });

    for (final (name, complete)
        in <(String, void Function(Completer<PokemonDetail>))>[
          ('a detail', (response) => response.complete(_pikachu)),
          (
            'a failure',
            (response) => response.completeError(const NetworkFailure()),
          ),
        ]) {
      test('does not emit $name after being closed', () async {
        final response = Completer<PokemonDetail>();
        when(() => getPokemonDetail(25)).thenAnswer((_) => response.future);
        final cubit = buildCubit();

        final loading = cubit.loadDetail(25);
        await cubit.close();
        complete(response);

        await expectLater(loading, completes);
        expect(cubit.state, const PokemonDetailLoading());
      });
    }
  });
}
