import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_local_data_source.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source.dart';
import 'package:pokedex/features/pokemon_detail/data/models/pokemon_detail_model.dart';
import 'package:pokedex/features/pokemon_detail/data/repositories/pokemon_detail_repository_impl.dart';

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

void main() {
  late _MockRemoteDataSource remote;
  late _MockLocalDataSource local;
  late PokemonDetailRepositoryImpl repository;

  setUpAll(() => registerFallbackValue(_cached));

  Future<PokemonDetailModel> askRemote() => remote.getPokemonDetail(25);

  Future<PokemonDetailModel?> readLocal() => local.getPokemonDetail(25);

  Future<void> saveLocal() => local.savePokemonDetail(any());

  setUp(() {
    remote = _MockRemoteDataSource();
    local = _MockLocalDataSource();
    repository = PokemonDetailRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
    when(askRemote).thenAnswer((_) async => _remote);
    when(readLocal).thenAnswer((_) async => null);
    when(saveLocal).thenAnswer((_) async {});
  });

  void saved() {
    when(readLocal).thenAnswer((_) async => _cached);
  }

  void apiThrows(Object error, [StackTrace? stackTrace]) {
    when(askRemote).thenAnswer(
      (_) async =>
          Error.throwWithStackTrace(error, stackTrace ?? StackTrace.current),
    );
  }

  Future<String> load([PokemonDetailRepositoryImpl? other]) async {
    final detail = await (other ?? repository).getPokemonDetail(25);
    return detail.name;
  }

  /// The API, or something in the way, did answer.
  final apiErrors = <(String, Object, Failure)>[
    (
      'a server error',
      const HttpStatusException(503),
      const ServerFailure(503),
    ),
    ('a 404', const HttpStatusException(404), const NotFoundFailure()),
    ('invalid data', const FormatException(), const DataFailure()),
  ];

  group('PokemonDetailRepositoryImpl.getPokemonDetail', () {
    test('row 1: gives and saves the response, even with saved data', () async {
      saved();

      expect(await load(), 'remote');
      verify(() => local.savePokemonDetail(_remote)).called(1);
      verifyNever(readLocal);
    });

    test('converts the whole model to an entity', () async {
      expect(await repository.getPokemonDetail(25), _remote.toEntity());
    });

    test('row 2: gives the saved data without connection', () async {
      saved();
      apiThrows(const NetworkException());

      expect(await load(), 'cached');
      verifyNever(saveLocal);
    });

    test('row 3: without saved data or connection, throws', () {
      apiThrows(const NetworkException());

      expect(load(), throwsA(const NetworkFailure()));
    });

    for (final (name, error, failure) in apiErrors) {
      test('row 4: throws on $name, even with saved data', () async {
        saved();
        apiThrows(error);

        await expectLater(load(), throwsA(failure));
        verifyNever(readLocal);
        verifyNever(saveLocal);
      });
    }

    test('row 5: throws an unknown error, even with saved data', () {
      saved();
      final bug = StateError('bug');
      apiThrows(bug);

      expect(load(), throwsA(same(bug)));
    });

    // With the real data source: it is the one that deletes the bad entry.
    test('row 6: deletes a bad entry and throws the Failure', () async {
      final store = FakeCacheStore({'detail:25': 'garbage'});
      final repository = PokemonDetailRepositoryImpl(
        remoteDataSource: remote,
        localDataSource: PokemonDetailLocalDataSourceImpl(cacheStore: store),
      );
      apiThrows(const NetworkException());

      await expectLater(load(repository), throwsA(const NetworkFailure()));
      expect(store.values, isEmpty);
    });

    test('row 7: throws the Failure if the cache cannot be read', () {
      when(readLocal).thenAnswer((_) async => throw StateError('read failed'));
      apiThrows(const NetworkException());

      expect(load(), throwsA(const NetworkFailure()));
    });

    test('row 8: gives the response even if it cannot be saved', () async {
      when(saveLocal).thenAnswer((_) async => throw StateError('write failed'));

      expect(await load(), 'remote');
    });

    test('throws the Failure with the original stack trace', () async {
      final originalTrace = StackTrace.fromString('original trace');
      apiThrows(const NetworkException(), originalTrace);

      try {
        await load();
        fail('getPokemonDetail should have thrown');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), originalTrace.toString());
      }
    });
  });
}
