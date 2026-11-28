import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'core/cache/cache_store.dart';
import 'core/network/api_client.dart';
import 'core/network/http_api_client.dart';
import 'features/pokemon_detail/data/datasources/pokemon_detail_local_data_source.dart';
import 'features/pokemon_detail/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source.dart';
import 'features/pokemon_detail/data/datasources/pokemon_detail_remote_data_source_impl.dart';
import 'features/pokemon_detail/data/repositories/pokemon_detail_repository_impl.dart';
import 'features/pokemon_detail/domain/repositories/pokemon_detail_repository.dart';
import 'features/pokemon_detail/domain/usecases/get_pokemon_detail.dart';
import 'features/pokemon_detail/presentation/cubits/pokemon_detail_cubit.dart';
import 'features/pokemon_list/data/datasources/pokemon_local_data_source.dart';
import 'features/pokemon_list/data/datasources/pokemon_local_data_source_impl.dart';
import 'features/pokemon_list/data/datasources/pokemon_remote_data_source.dart';
import 'features/pokemon_list/data/datasources/pokemon_remote_data_source_impl.dart';
import 'features/pokemon_list/data/repositories/pokemon_repository_impl.dart';
import 'features/pokemon_list/domain/repositories/pokemon_repository.dart';
import 'features/pokemon_list/domain/usecases/get_pokemon_page.dart';
import 'features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart';

final getIt = GetIt.instance;

void configureDependencies({required CacheStore cacheStore}) {
  getIt
    ..registerLazySingleton<CacheStore>(() => cacheStore)
    ..registerLazySingleton<http.Client>(http.Client.new)
    ..registerLazySingleton<ApiClient>(() => HttpApiClient(client: getIt()))
    ..registerLazySingleton<PokemonRemoteDataSource>(
      () => PokemonRemoteDataSourceImpl(apiClient: getIt()),
    )
    ..registerLazySingleton<PokemonLocalDataSource>(
      () => PokemonLocalDataSourceImpl(cacheStore: getIt()),
    )
    ..registerLazySingleton<PokemonRepository>(
      () => PokemonRepositoryImpl(
        remoteDataSource: getIt(),
        localDataSource: getIt(),
      ),
    )
    ..registerLazySingleton(() => GetPokemonPage(repository: getIt()))
    ..registerFactory(() => PokemonListCubit(getPokemonPage: getIt()))
    ..registerLazySingleton<PokemonDetailRemoteDataSource>(
      () => PokemonDetailRemoteDataSourceImpl(apiClient: getIt()),
    )
    ..registerLazySingleton<PokemonDetailLocalDataSource>(
      () => PokemonDetailLocalDataSourceImpl(cacheStore: getIt()),
    )
    ..registerLazySingleton<PokemonDetailRepository>(
      () => PokemonDetailRepositoryImpl(
        remoteDataSource: getIt(),
        localDataSource: getIt(),
      ),
    )
    ..registerLazySingleton(() => GetPokemonDetail(repository: getIt()))
    ..registerFactory(() => PokemonDetailCubit(getPokemonDetail: getIt()));
}
