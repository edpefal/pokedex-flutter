import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/network/api_client.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_remote_data_source_impl.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;
  late PokemonRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dataSource = PokemonRemoteDataSourceImpl(apiClient: apiClient);
  });

  group('PokemonRemoteDataSourceImpl.getPokemonPage', () {
    test('requests the page for the given limit and offset', () async {
      when(
        () => apiClient.getJson(any()),
      ).thenAnswer((_) async => {'next': null, 'results': <Object>[]});

      await dataSource.getPokemonPage(offset: 40, limit: 20);

      verify(() => apiClient.getJson('pokemon?limit=20&offset=40')).called(1);
      verifyNoMoreInteractions(apiClient);
    });

    test('reads next and results from the response', () async {
      const nextUrl = 'https://pokeapi.co/api/v2/pokemon?offset=2&limit=2';
      when(() => apiClient.getJson(any())).thenAnswer(
        (_) async => {
          'count': 1351,
          'next': nextUrl,
          'results': [
            {
              'name': 'bulbasaur',
              'url': 'https://pokeapi.co/api/v2/pokemon/1/',
            },
            {'name': 'ivysaur', 'url': 'https://pokeapi.co/api/v2/pokemon/2/'},
          ],
        },
      );

      final page = await dataSource.getPokemonPage(offset: 0, limit: 2);

      expect(page.next, nextUrl);
      expect(page.results.map((model) => model.id), [1, 2]);
      expect(page.results.map((model) => model.name), ['bulbasaur', 'ivysaur']);
    });

    test('lets the client exceptions through', () {
      when(
        () => apiClient.getJson(any()),
      ).thenAnswer((_) async => throw const NetworkException());

      expect(
        dataSource.getPokemonPage(offset: 0, limit: 20),
        throwsA(isA<NetworkException>()),
      );
    });
  });
}
