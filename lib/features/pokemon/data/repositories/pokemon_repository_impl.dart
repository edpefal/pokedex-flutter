import '../../../../core/cache/network_first.dart';
import '../../domain/entities/pokemon_page.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../datasources/pokemon_local_data_source.dart';
import '../datasources/pokemon_remote_data_source.dart';
import '../models/pokemon_page_model.dart';

final class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final PokemonRemoteDataSource _remoteDataSource;
  final PokemonLocalDataSource _localDataSource;

  @override
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required int limit,
  }) async {
    // networkFirst also turns the errors into failures.
    final model = await networkFirst<PokemonPageModel>(
      fetch: () =>
          _remoteDataSource.getPokemonPage(offset: offset, limit: limit),
      readCache: () =>
          _localDataSource.getPokemonPage(offset: offset, limit: limit),
      writeCache: (page) =>
          _localDataSource.savePokemonPage(page, offset: offset, limit: limit),
    );
    return model.toEntity();
  }
}
