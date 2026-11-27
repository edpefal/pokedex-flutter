import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_detail_remote_data_source.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_detail_model.dart';
import 'package:pokedex/features/pokemon/data/repositories/pokemon_detail_repository_impl.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_detail.dart';

class _MockRemoteDataSource extends Mock
    implements PokemonDetailRemoteDataSource {}

void main() {
  late _MockRemoteDataSource dataSource;
  late PokemonDetailRepositoryImpl repository;

  setUp(() {
    dataSource = _MockRemoteDataSource();
    repository = PokemonDetailRepositoryImpl(remoteDataSource: dataSource);
  });

  Future<PokemonDetail> getDetail() => repository.getPokemonDetail(25);

  void dataSourceThrows(Object error, [StackTrace? stackTrace]) {
    when(() => dataSource.getPokemonDetail(25)).thenAnswer(
      (_) async =>
          Error.throwWithStackTrace(error, stackTrace ?? StackTrace.current),
    );
  }

  group('PokemonDetailRepositoryImpl.getPokemonDetail', () {
    test('converts the model to an entity', () async {
      const model = PokemonDetailModel(
        id: 25,
        name: 'pikachu',
        spriteUrl: null,
        height: 4,
        weight: 60,
        types: ['electric'],
        abilities: [],
        stats: [],
      );
      when(
        () => dataSource.getPokemonDetail(25),
      ).thenAnswer((_) async => model);

      expect(await getDetail(), model.toEntity());
    });

    final cases = <String, (Object, Failure)>{
      'a network error': (const NetworkException(), const NetworkFailure()),
      'a server error': (
        const HttpStatusException(503),
        const ServerFailure(503),
      ),
      'a 404': (const HttpStatusException(404), const NotFoundFailure()),
      'invalid data': (const FormatException(), const DataFailure()),
    };

    for (final MapEntry(key: name, value: (error, failure)) in cases.entries) {
      test('throws ${failure.runtimeType} on $name', () {
        dataSourceThrows(error);

        expect(getDetail(), throwsA(failure));
      });
    }

    test('throws the Failure with the original stack trace', () async {
      final originalTrace = StackTrace.fromString('original trace');
      dataSourceThrows(const NetworkException(), originalTrace);

      try {
        await getDetail();
        fail('getPokemonDetail should have thrown');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), originalTrace.toString());
      }
    });

    test('rethrows an unknown error instead of hiding it', () {
      final bug = StateError('bug');
      dataSourceThrows(bug);

      expect(getDetail(), throwsA(same(bug)));
    });
  });
}
