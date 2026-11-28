import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_store.dart';
import 'package:pokedex/core/network/api_client.dart';
import 'package:pokedex/core/network/http_api_client.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_local_data_source.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source_impl.dart';
import 'package:pokedex/features/pokemon_detail/data/repositories/pokemon_detail_repository_impl.dart';
import 'package:pokedex/features/pokemon_detail/domain/repositories/pokemon_detail_repository.dart';
import 'package:pokedex/features/pokemon_detail/domain/usecases/get_pokemon_detail.dart';
import 'package:pokedex/features/pokemon_detail/presentation/cubits/pokemon_detail_cubit.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_local_data_source.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_remote_data_source.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_remote_data_source_impl.dart';
import 'package:pokedex/features/pokemon_list/data/repositories/pokemon_repository_impl.dart';
import 'package:pokedex/features/pokemon_list/domain/repositories/pokemon_repository.dart';
import 'package:pokedex/features/pokemon_list/domain/usecases/get_pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart';
import 'package:pokedex/injection.dart';

import 'helpers/fake_cache_store.dart';

void main() {
  late FakeCacheStore cacheStore;

  setUp(() {
    cacheStore = FakeCacheStore();
    configureDependencies(cacheStore: cacheStore);
  });
  tearDown(getIt.reset);

  test('registers the given store as the CacheStore', () {
    expect(getIt<CacheStore>(), same(cacheStore));
  });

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

  test('registers the list local data source under its interface', () {
    expect(getIt<PokemonLocalDataSource>(), isA<PokemonLocalDataSourceImpl>());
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

  test('registers the detail data layer under its interfaces', () {
    expect(
      getIt<PokemonDetailRemoteDataSource>(),
      isA<PokemonDetailRemoteDataSourceImpl>(),
    );
    expect(
      getIt<PokemonDetailRepository>(),
      isA<PokemonDetailRepositoryImpl>(),
    );
  });

  test('registers the detail local data source under its interface', () {
    expect(
      getIt<PokemonDetailLocalDataSource>(),
      isA<PokemonDetailLocalDataSourceImpl>(),
    );
  });

  test('registers the detail use case as a singleton', () {
    expect(getIt<GetPokemonDetail>(), same(getIt<GetPokemonDetail>()));
  });

  test('creates a new detail cubit every time', () async {
    final first = getIt<PokemonDetailCubit>();
    final second = getIt<PokemonDetailCubit>();

    expect(first, isNot(same(second)));

    await first.close();
    await second.close();
  });
}
