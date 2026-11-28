import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokemon/domain/usecases/get_pokemon_detail.dart';
import 'package:pokedex/features/pokemon/presentation/cubits/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokemon/presentation/cubits/pokemon_detail_state.dart';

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

const _cached = PokemonDetail(
  id: 25,
  name: 'cached-pikachu',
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
    when(() => getPokemonDetail(25)).thenAnswer((_) => Stream.value(_pikachu));
  }

  void answerWithFailure() {
    when(
      () => getPokemonDetail(25),
    ).thenAnswer((_) => Stream.error(const NetworkFailure()));
  }

  /// The stream is controlled by the test.
  StreamController<PokemonDetail> answerLater() {
    final controller = StreamController<PokemonDetail>();
    when(() => getPokemonDetail(25)).thenAnswer((_) => controller.stream);
    return controller;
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

    blocTest<PokemonDetailCubit, PokemonDetailState>(
      'emits the cached detail and then the new one',
      setUp: () => when(
        () => getPokemonDetail(25),
      ).thenAnswer((_) => Stream.fromIterable([_cached, _pikachu])),
      build: buildCubit,
      act: (cubit) => cubit.loadDetail(25),
      expect: () => const [
        PokemonDetailLoading(),
        PokemonDetailLoaded(_cached),
        PokemonDetailLoaded(_pikachu),
      ],
    );

    blocTest<PokemonDetailCubit, PokemonDetailState>(
      'does not emit again if the new detail is the same',
      setUp: () => when(
        () => getPokemonDetail(25),
      ).thenAnswer((_) => Stream.fromIterable([_pikachu, _pikachu])),
      build: buildCubit,
      act: (cubit) => cubit.loadDetail(25),
      expect: () => const [
        PokemonDetailLoading(),
        PokemonDetailLoaded(_pikachu),
      ],
    );

    test('shows the cached detail while the new one has not arrived', () async {
      final response = answerLater();
      final cubit = buildCubit();

      final loading = cubit.loadDetail(25);
      response.add(_cached);
      await pumpEventQueue();

      expect(cubit.state, const PokemonDetailLoaded(_cached));

      await response.close();
      await loading;
      await cubit.close();
    });

    test('keeps the cached detail and lets a bug through', () async {
      final bug = StateError('bug');
      final response = answerLater();
      final cubit = buildCubit();

      final loading = cubit.loadDetail(25);
      final expectation = expectLater(loading, throwsA(same(bug)));
      response
        ..add(_cached)
        ..addError(bug);
      unawaited(response.close());
      await expectation;

      expect(cubit.state, const PokemonDetailLoaded(_cached));
      await cubit.close();
    });

    test('ignores a second call while the first one is loading', () async {
      final response = answerLater();
      final cubit = buildCubit();

      final first = cubit.loadDetail(25);
      final second = cubit.loadDetail(25);
      response.add(_pikachu);
      unawaited(response.close());
      await Future.wait([first, second]);

      verify(() => getPokemonDetail(25)).called(1);
      await cubit.close();
    });

    for (final (name, send)
        in <(String, void Function(StreamController<PokemonDetail>))>[
          ('a detail', (response) => response.add(_pikachu)),
          (
            'a failure',
            (response) => response.addError(const NetworkFailure()),
          ),
        ]) {
      test('does not emit $name after being closed', () async {
        final response = answerLater();
        final cubit = buildCubit();

        final loading = cubit.loadDetail(25);
        await cubit.close();
        send(response);
        unawaited(response.close());

        await expectLater(loading, completes);
        expect(cubit.state, const PokemonDetailLoading());
      });
    }
  });
}
