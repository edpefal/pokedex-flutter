import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/network/api_client.dart';
import 'package:pokedex/core/network/http_api_client.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_remote_data_source.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_remote_data_source_impl.dart';
import 'package:pokedex/features/pokemon/data/repositories/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokemon/domain/repositories/pokemon_repository.dart';
import 'package:pokedex/features/pokemon/domain/usecases/get_pokemon_page.dart';
import 'package:pokedex/features/pokemon/presentation/cubits/pokemon_list_cubit.dart';
import 'package:pokedex/injection.dart';

void main() {
  setUp(configureDependencies);
  tearDown(getIt.reset);

  test('registers HttpApiClient as the ApiClient', () {
    expect(getIt<ApiClient>(), isA<HttpApiClient>());
  });

  test('registers the Pokémon data layer under its interfaces', () {
    expect(
      getIt<PokemonRemoteDataSource>(),
      isA<PokemonRemoteDataSourceImpl>(),
    );
    expect(getIt<PokemonRepository>(), isA<PokemonRepositoryImpl>());
  });

  test('registers the use case as a singleton', () {
    expect(getIt<GetPokemonPage>(), same(getIt<GetPokemonPage>()));
  });

  test('creates a new list cubit every time', () async {
    final first = getIt<PokemonListCubit>();
    final second = getIt<PokemonListCubit>();

    expect(first, isNot(same(second)));

    await first.close();
    await second.close();
  });
}
