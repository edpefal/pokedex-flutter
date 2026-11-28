import '../models/pokemon_page_model.dart';

abstract interface class PokemonLocalDataSource {
  /// Null if the page is not saved or cannot be read.
  Future<PokemonPageModel?> getPokemonPage({
    required int offset,
    required int limit,
  });

  /// Throws if the page cannot be saved.
  Future<void> savePokemonPage(
    PokemonPageModel page, {
    required int offset,
    required int limit,
  });
}
