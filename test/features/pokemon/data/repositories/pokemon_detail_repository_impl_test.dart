import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_detail_local_data_source.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_detail_remote_data_source.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_detail_model.dart';
import 'package:pokedex/features/pokemon/data/repositories/pokemon_detail_repository_impl.dart';

import '../../../../helpers/fake_cache_store.dart';

class _MockRemoteDataSource extends Mock
    implements PokemonDetailRemoteDataSource {}

class _MockLocalDataSource extends Mock
    implements PokemonDetailLocalDataSource {}

PokemonDetailModel _model(String name) {
  return PokemonDetailModel(
    id: 25,
    name: name,
    spriteUrl: null,
    height: 4,
    weight: 60,
    types: const ['electric'],
    abilities: const [],
    stats: const [],
  );
}

final _cached = _model('cached');
final _remote = _model('remote');
final _now = DateTime.utc(2026, 11, 27, 18);

CacheEntry<PokemonDetailModel> _entry(Duration age) {
  return CacheEntry(value: _cached, cachedAt: _now.subtract(age));
}

const _fresh = Duration(hours: 1);
const _expired = Duration(hours: 30);

void main() {
  late _MockRemoteDataSource remote;
  late _MockLocalDataSource local;
  late PokemonDetailRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(_entry(_fresh)));

  setUp(() {
    remote = _MockRemoteDataSource();
    local = _MockLocalDataSource();
    repository = PokemonDetailRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
      now: () => _now,
    );
    when(() => local.getPokemonDetail(25)).thenAnswer((_) async => null);
    when(() => local.savePokemonDetail(any())).thenAnswer((_) async {});
    when(() => remote.getPokemonDetail(25)).thenAnswer((_) async => _remote);
  });

  void cached(Duration age) {
    when(() => local.getPokemonDetail(25)).thenAnswer((_) async => _entry(age));
  }

  void apiThrows(Object error, [StackTrace? stackTrace]) {
    when(() => remote.getPokemonDetail(25)).thenAnswer(
      (_) async =>
          Error.throwWithStackTrace(error, stackTrace ?? StackTrace.current),
    );
  }

  /// The names of the details that the stream gives until it ends.
  Future<List<String>> names() {
    return repository
        .getPokemonDetail(25)
        .map((detail) => detail.name)
        .toList();
  }

  CacheEntry<PokemonDetailModel> savedEntry() {
    return verify(() => local.savePokemonDetail(captureAny())).captured.single
        as CacheEntry<PokemonDetailModel>;
  }

  final knownErrors = <(String, Object, Failure)>[
    ('no network', const NetworkException(), const NetworkFailure()),
    ('a timeout', TimeoutException('slow'), const NetworkFailure()),
    ('a 5xx', const HttpStatusException(503), const ServerFailure(503)),
  ];
  final otherKnownErrors = <(String, Object, Failure)>[
    ('a 404', const HttpStatusException(404), const NotFoundFailure()),
    ('another 4xx', const HttpStatusException(400), const DataFailure()),
    ('invalid data', const FormatException(), const DataFailure()),
  ];

  group('PokemonDetailRepositoryImpl.getPokemonDetail', () {
    test('row 1: gives a fresh entry without asking the API', () async {
      cached(_fresh);

      expect(await names(), ['cached']);
      verifyNever(() => remote.getPokemonDetail(any()));
    });

    test('row 2: without an entry, gives and saves the response', () async {
      expect(await names(), ['remote']);

      final saved = savedEntry();
      expect(saved.value, same(_remote));
      expect(saved.cachedAt, _now);
    });

    for (final (name, error, failure) in [
      ...knownErrors,
      ...otherKnownErrors,
    ]) {
      test('row 3: without an entry, fails on $name', () {
        apiThrows(error);

        expect(
          repository.getPokemonDetail(25),
          emitsInOrder([emitsError(failure), emitsDone]),
        );
      });
    }

    test('row 4: gives the expired entry and then the new one', () async {
      cached(_expired);

      expect(await names(), ['cached', 'remote']);
      expect(savedEntry().cachedAt, _now);
    });

    for (final (row, errors) in [(5, knownErrors), (6, otherKnownErrors)]) {
      for (final (name, error, _) in errors) {
        test('row $row: gives only the expired entry on $name', () async {
          cached(_expired);
          apiThrows(error);

          expect(await names(), ['cached']);
          verifyNever(() => local.savePokemonDetail(any()));
        });
      }
    }

    test('row 7: throws an unknown error as it is', () {
      final bug = StateError('bug');
      apiThrows(bug);

      expect(
        repository.getPokemonDetail(25),
        emitsInOrder([emitsError(same(bug)), emitsDone]),
      );
    });

    test('row 7: gives the expired entry before the unknown error', () {
      cached(_expired);
      final bug = StateError('bug');
      apiThrows(bug);

      expect(
        repository.getPokemonDetail(25).map((detail) => detail.name),
        emitsInOrder(['cached', emitsError(same(bug)), emitsDone]),
      );
    });

    // With the real data source: it is the one that deletes the bad entry.
    for (final (row, apiWorks) in [(2, true), (3, false)]) {
      test('row 8: deletes a bad entry and goes on as in row $row', () async {
        final store = FakeCacheStore({'detail:25': 'garbage'});
        final repository = PokemonDetailRepositoryImpl(
          remoteDataSource: remote,
          localDataSource: PokemonDetailLocalDataSourceImpl(cacheStore: store),
          now: () => _now,
        );
        if (!apiWorks) apiThrows(const NetworkException());

        final stream = repository.getPokemonDetail(25).map((d) => d.name);

        if (apiWorks) {
          expect(await stream.toList(), ['remote']);
          expect(store.values['detail:25'], isA<Map<dynamic, dynamic>>());
        } else {
          await expectLater(stream, emitsError(const NetworkFailure()));
          expect(store.values, isEmpty);
        }
      });
    }

    test('row 9: asks the API when the cache cannot be read', () async {
      when(
        () => local.getPokemonDetail(25),
      ).thenAnswer((_) async => throw StateError('read failed'));

      expect(await names(), ['remote']);
    });

    test('row 10: gives the response even if it cannot be saved', () async {
      when(
        () => local.savePokemonDetail(any()),
      ).thenAnswer((_) async => throw StateError('write failed'));

      expect(await names(), ['remote']);
    });

    test('throws the Failure with the original stack trace', () async {
      final originalTrace = StackTrace.fromString('original trace');
      apiThrows(const NetworkException(), originalTrace);

      try {
        await names();
        fail('the stream should have failed');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), originalTrace.toString());
      }
    });
  });
}
