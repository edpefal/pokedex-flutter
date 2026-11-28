import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon_list/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/domain/entities/pokemon_summary.dart';
import 'package:pokedex/features/pokemon_list/domain/usecases/get_pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart';
import 'package:pokedex/features/pokemon_list/presentation/cubits/pokemon_list_state.dart';

class _MockGetPokemonPage extends Mock implements GetPokemonPage {}

PokemonSummary _pokemon(int id) {
  return PokemonSummary(id: id, name: 'pokemon-$id', spriteUrl: 'url-$id');
}

void main() {
  final first = _pokemon(1);
  final second = _pokemon(2);
  final third = _pokemon(3);

  final firstPage = PokemonPage(items: [first], hasMore: true);
  final secondPage = PokemonPage(items: [second], hasMore: true);

  final firstLoaded = PokemonListLoaded(items: [first], hasMore: true);
  final loadingMore = PokemonListLoaded(
    items: [first],
    hasMore: true,
    isLoadingMore: true,
  );
  final loadMoreFailed = PokemonListLoaded(
    items: [first],
    hasMore: true,
    loadMoreFailure: const NetworkFailure(),
  );

  late _MockGetPokemonPage getPokemonPage;

  setUp(() => getPokemonPage = _MockGetPokemonPage());

  PokemonListCubit buildCubit() {
    return PokemonListCubit(getPokemonPage: getPokemonPage);
  }

  void answer(int offset, PokemonPage page) {
    when(
      () => getPokemonPage(offset: offset, limit: 20),
    ).thenAnswer((_) async => page);
  }

  void answerWithFailure(int offset, Failure failure) {
    when(
      () => getPokemonPage(offset: offset, limit: 20),
    ).thenAnswer((_) async => throw failure);
  }

  Completer<PokemonPage> answerLater(int offset) {
    final completer = Completer<PokemonPage>();
    when(
      () => getPokemonPage(offset: offset, limit: 20),
    ).thenAnswer((_) => completer.future);
    return completer;
  }

  void verifyRequests(int offset, int times) {
    verify(() => getPokemonPage(offset: offset, limit: 20)).called(times);
  }

  void verifyNoRequests() {
    verifyNever(
      () => getPokemonPage(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    );
  }

  test('starts loading', () {
    expect(buildCubit().state, const PokemonListLoading());
  });

  group('loadFirstPage', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'emits the list',
      setUp: () => answer(0, firstPage),
      build: buildCubit,
      act: (cubit) => cubit.loadFirstPage(),
      expect: () => [const PokemonListLoading(), firstLoaded],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'emits empty when there are no items',
      setUp: () => answer(0, const PokemonPage(items: [], hasMore: false)),
      build: buildCubit,
      act: (cubit) => cubit.loadFirstPage(),
      expect: () => [const PokemonListLoading(), const PokemonListEmpty()],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'emits the failure',
      setUp: () => answerWithFailure(0, const ServerFailure(500)),
      build: buildCubit,
      act: (cubit) => cubit.loadFirstPage(),
      expect: () => [
        const PokemonListLoading(),
        const PokemonListError(ServerFailure(500)),
      ],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'can retry after a failure',
      setUp: () => answer(0, firstPage),
      build: buildCubit,
      seed: () => const PokemonListError(NetworkFailure()),
      act: (cubit) => cubit.loadFirstPage(),
      expect: () => [const PokemonListLoading(), firstLoaded],
    );

    test('ignores a second call while the first one is loading', () async {
      final completer = answerLater(0);
      final cubit = buildCubit();

      final firstCall = cubit.loadFirstPage();
      final secondCall = cubit.loadFirstPage();
      completer.complete(firstPage);
      await Future.wait([firstCall, secondCall]);

      verifyRequests(0, 1);
      expect(cubit.state, firstLoaded);
    });

    test('does not emit after being closed', () async {
      final completer = answerLater(0);
      final cubit = buildCubit();

      final call = cubit.loadFirstPage();
      await cubit.close();
      completer.complete(firstPage);

      await expectLater(call, completes);
    });
  });

  group('loadMore', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'appends the next page',
      setUp: () {
        answer(0, firstPage);
        answer(20, secondPage);
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadFirstPage();
        await cubit.loadMore();
      },
      skip: 2,
      expect: () => [
        loadingMore,
        PokemonListLoaded(items: [first, second], hasMore: true),
      ],
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'computes offsets from the loaded pages and skips repeated ids',
      setUp: () {
        answer(0, firstPage);
        answer(20, PokemonPage(items: [first, second], hasMore: true));
        answer(40, PokemonPage(items: [third], hasMore: false));
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadFirstPage();
        await cubit.loadMore();
        await cubit.loadMore();
      },
      verify: (cubit) {
        verifyRequests(20, 1);
        verifyRequests(40, 1);
        expect(
          cubit.state,
          PokemonListLoaded(items: [first, second, third], hasMore: false),
        );
      },
    );

    test('makes a single request when called twice in a row', () async {
      answer(0, firstPage);
      final completer = answerLater(20);
      final cubit = buildCubit();
      await cubit.loadFirstPage();

      final firstCall = cubit.loadMore();
      final secondCall = cubit.loadMore();
      completer.complete(secondPage);
      await Future.wait([firstCall, secondCall]);

      verifyRequests(20, 1);
    });

    blocTest<PokemonListCubit, PokemonListState>(
      'keeps the list when it fails',
      setUp: () {
        answer(0, firstPage);
        answerWithFailure(20, const NetworkFailure());
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadFirstPage();
        await cubit.loadMore();
      },
      skip: 2,
      expect: () => [loadingMore, loadMoreFailed],
    );

    final ignoredStates = <String, PokemonListState>{
      'while loading the first page': const PokemonListLoading(),
      'on an empty list': const PokemonListEmpty(),
      'after a first page error': const PokemonListError(NetworkFailure()),
      'while already loading more': loadingMore,
      'at the end of the list': PokemonListLoaded(
        items: [first],
        hasMore: false,
      ),
      'after a failure, so scrolling does not retry': loadMoreFailed,
    };

    for (final MapEntry(key: name, value: seeded) in ignoredStates.entries) {
      blocTest<PokemonListCubit, PokemonListState>(
        'does nothing $name',
        build: buildCubit,
        seed: () => seeded,
        act: (cubit) => cubit.loadMore(),
        expect: () => <PokemonListState>[],
        verify: (_) => verifyNoRequests(),
      );
    }

    test('does not emit after being closed', () async {
      answer(0, firstPage);
      final completer = answerLater(20);
      final cubit = buildCubit();
      await cubit.loadFirstPage();

      final call = cubit.loadMore();
      await cubit.close();
      completer.complete(secondPage);

      await expectLater(call, completes);
    });

    test('drops a stale page if the list was reloaded meanwhile', () async {
      answer(0, firstPage);
      final completer = answerLater(20);
      final cubit = buildCubit();
      await cubit.loadFirstPage();

      final staleCall = cubit.loadMore();
      await cubit.loadFirstPage();
      completer.complete(secondPage);
      await staleCall;

      expect(cubit.state, firstLoaded);
    });
  });

  group('retryLoadMore', () {
    blocTest<PokemonListCubit, PokemonListState>(
      'clears the failure and requests the same page again',
      setUp: () {
        answer(0, firstPage);
        var attempts = 0;
        when(() => getPokemonPage(offset: 20, limit: 20)).thenAnswer((_) async {
          if (attempts++ == 0) throw const NetworkFailure();
          return secondPage;
        });
      },
      build: buildCubit,
      act: (cubit) async {
        await cubit.loadFirstPage();
        await cubit.loadMore();
        await cubit.retryLoadMore();
      },
      skip: 4,
      expect: () => [
        firstLoaded,
        loadingMore,
        PokemonListLoaded(items: [first, second], hasMore: true),
      ],
      verify: (_) => verifyRequests(20, 2),
    );

    blocTest<PokemonListCubit, PokemonListState>(
      'does nothing without a failure',
      build: buildCubit,
      seed: () => firstLoaded,
      act: (cubit) => cubit.retryLoadMore(),
      expect: () => <PokemonListState>[],
      verify: (_) => verifyNoRequests(),
    );
  });
}
