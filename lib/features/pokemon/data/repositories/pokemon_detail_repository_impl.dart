import '../../../../core/cache/network_first.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/repositories/pokemon_detail_repository.dart';
import '../datasources/pokemon_detail_local_data_source.dart';
import '../datasources/pokemon_detail_remote_data_source.dart';
import '../models/pokemon_detail_model.dart';

final class PokemonDetailRepositoryImpl implements PokemonDetailRepository {
  PokemonDetailRepositoryImpl({
    required this._remoteDataSource,
    required this._localDataSource,
  });

  final PokemonDetailRemoteDataSource _remoteDataSource;
  final PokemonDetailLocalDataSource _localDataSource;

  @override
  Future<PokemonDetail> getPokemonDetail(int id) async {
    // networkFirst also turns the errors into failures.
    final model = await networkFirst<PokemonDetailModel>(
      fetch: () => _remoteDataSource.getPokemonDetail(id),
      readCache: () => _localDataSource.getPokemonDetail(id),
      writeCache: _localDataSource.savePokemonDetail,
    );
    return model.toEntity();
  }
}
