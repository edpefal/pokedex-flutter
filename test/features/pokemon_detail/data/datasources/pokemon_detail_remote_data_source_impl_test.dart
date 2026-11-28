import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/core/network/api_client.dart';
import 'package:pokedex/core/network/network_exception.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source_impl.dart';

class _MockApiClient extends Mock implements ApiClient {}

void main() {
  late _MockApiClient apiClient;
  late PokemonDetailRemoteDataSourceImpl dataSource;

  setUp(() {
    apiClient = _MockApiClient();
    dataSource = PokemonDetailRemoteDataSourceImpl(apiClient: apiClient);
  });

  void apiReturns(Map<String, dynamic> json) {
    when(() => apiClient.getJson(any())).thenAnswer((_) async => json);
  }

  const json = <String, dynamic>{
    'id': 25,
    'name': 'pikachu',
    'height': 4,
    'weight': 60,
    'sprites': <String, dynamic>{'front_default': null},
    'types': <dynamic>[],
    'abilities': <dynamic>[],
    'stats': <dynamic>[],
  };

  group('PokemonDetailRemoteDataSourceImpl.getPokemonDetail', () {
    test('requests the detail of the given id', () async {
      apiReturns(json);

      await dataSource.getPokemonDetail(25);

      verify(() => apiClient.getJson('pokemon/25/')).called(1);
    });

    test('reads the model from the response', () async {
      apiReturns(json);

      final model = await dataSource.getPokemonDetail(25);

      expect(model.name, 'pikachu');
      expect(model.weight, 60);
    });

    test('lets the client exceptions through', () {
      when(
        () => apiClient.getJson(any()),
      ).thenAnswer((_) async => throw const NetworkException());

      expect(dataSource.getPokemonDetail(25), throwsA(isA<NetworkException>()));
    });
  });
}
