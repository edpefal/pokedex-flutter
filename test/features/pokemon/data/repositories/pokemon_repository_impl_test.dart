import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_remote_data_source.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_page_model.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_summary_model.dart';
import 'package:pokedex/features/pokemon/data/repositories/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_page.dart';

class _MockRemoteDataSource extends Mock implements PokemonRemoteDataSource {}

void main() {
  late _MockRemoteDataSource dataSource;
  late PokemonRepositoryImpl repository;

  setUp(() {
    dataSource = _MockRemoteDataSource();
    repository = PokemonRepositoryImpl(remoteDataSource: dataSource);
  });

  Future<PokemonPage> getPage() {
    return repository.getPokemonPage(offset: 20, limit: 20);
  }

  void dataSourceThrows(Object error, [StackTrace? stackTrace]) {
    when(() => dataSource.getPokemonPage(offset: 20, limit: 20)).thenAnswer(
      (_) async =>
          Error.throwWithStackTrace(error, stackTrace ?? StackTrace.current),
    );
  }

  group('PokemonRepositoryImpl.getPokemonPage', () {
    test('converts the model to entities', () async {
      const model = PokemonPageModel(
        next: 'next-url',
        results: [PokemonSummaryModel(id: 25, name: 'pikachu')],
      );
      when(
        () => dataSource.getPokemonPage(offset: 20, limit: 20),
      ).thenAnswer((_) async => model);

      expect(await getPage(), model.toEntity());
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

        expect(getPage(), throwsA(failure));
      });
    }

    test('throws the Failure with the original stack trace', () async {
      final originalTrace = StackTrace.fromString('original trace');
      dataSourceThrows(const NetworkException(), originalTrace);

      try {
        await getPage();
        fail('getPokemonPage should have thrown');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), originalTrace.toString());
      }
    });

    test('rethrows an unknown error instead of hiding it', () {
      final bug = StateError('bug');
      dataSourceThrows(bug);

      expect(getPage(), throwsA(same(bug)));
    });
  });
}
