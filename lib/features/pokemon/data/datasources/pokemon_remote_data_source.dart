import '../models/pokemon_page_model.dart';

abstract interface class PokemonRemoteDataSource {
  /// Throws the request errors of the API client, plus `TypeError` or
  /// `FormatException` if the response does not have the expected shape.
  Future<PokemonPageModel> getPokemonPage({
    required int offset,
    required int limit,
  });
}
