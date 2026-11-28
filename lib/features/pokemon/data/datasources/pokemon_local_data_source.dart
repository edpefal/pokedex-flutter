import '../../../../core/cache/cache_entry.dart';
import '../models/pokemon_page_model.dart';

abstract interface class PokemonLocalDataSource {
  Future<CacheEntry<PokemonPageModel>?> getPokemonPage({
    required int offset,
    required int limit,
  });

  Future<void> savePokemonPage(
    CacheEntry<PokemonPageModel> entry, {
    required int offset,
    required int limit,
  });
}
