import '../../../../core/error/failure_mapper.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/repositories/pokemon_detail_repository.dart';
import '../datasources/pokemon_detail_remote_data_source.dart';

final class PokemonDetailRepositoryImpl implements PokemonDetailRepository {
  PokemonDetailRepositoryImpl({required this._remoteDataSource});

  final PokemonDetailRemoteDataSource _remoteDataSource;

  @override
  Future<PokemonDetail> getPokemonDetail(int id) async {
    try {
      final model = await _remoteDataSource.getPokemonDetail(id);
      return model.toEntity();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(toFailure(error, stackTrace), stackTrace);
    }
  }
}
