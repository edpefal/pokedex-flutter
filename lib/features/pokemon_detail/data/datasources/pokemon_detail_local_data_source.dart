import '../models/pokemon_detail_model.dart';

abstract interface class PokemonDetailLocalDataSource {
  /// Null if the detail is not saved or cannot be read.
  Future<PokemonDetailModel?> getPokemonDetail(int id);

  /// Throws if the detail cannot be saved.
  Future<void> savePokemonDetail(PokemonDetailModel detail);
}
