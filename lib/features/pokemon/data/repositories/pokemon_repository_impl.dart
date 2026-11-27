import '../../../../core/error/failure_mapper.dart';
import '../../domain/entities/pokemon_page.dart';
import '../../domain/repositories/pokemon_repository.dart';
import '../datasources/pokemon_remote_data_source.dart';

final class PokemonRepositoryImpl implements PokemonRepository {
  PokemonRepositoryImpl({required this._remoteDataSource});

  final PokemonRemoteDataSource _remoteDataSource;

  @override
  Future<PokemonPage> getPokemonPage({
    required int offset,
    required int limit,
  }) async {
    try {
      final model = await _remoteDataSource.getPokemonPage(
        offset: offset,
        limit: limit,
      );
      return model.toEntity();
    } catch (error, stackTrace) {
      Error.throwWithStackTrace(toFailure(error, stackTrace), stackTrace);
    }
  }
}
