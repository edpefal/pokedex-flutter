import '../../../../core/cache/cache_first.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/repositories/pokemon_detail_repository.dart';
import '../datasources/pokemon_detail_local_data_source.dart';
import '../datasources/pokemon_detail_remote_data_source.dart';
import '../models/pokemon_detail_model.dart';

final class PokemonDetailRepositoryImpl implements PokemonDetailRepository {
  PokemonDetailRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
    required this._now,
  });

  final PokemonDetailRemoteDataSource _remoteDataSource;
  final PokemonDetailLocalDataSource _localDataSource;
  final Clock _now;

  @override
  Stream<PokemonDetail> getPokemonDetail(int id) {
    return cacheFirst<PokemonDetailModel>(
      readCache: () => _localDataSource.getPokemonDetail(id),
      fetch: () => _remoteDataSource.getPokemonDetail(id),
      writeCache: _localDataSource.savePokemonDetail,
      now: _now,
    ).map((model) => model.toEntity());
  }
}
