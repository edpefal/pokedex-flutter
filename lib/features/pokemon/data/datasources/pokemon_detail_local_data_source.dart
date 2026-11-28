import '../../../../core/cache/cache_entry.dart';
import '../models/pokemon_detail_model.dart';

abstract interface class PokemonDetailLocalDataSource {
  /// Null if the detail is not saved or its entry cannot be read.
  Future<CacheEntry<PokemonDetailModel>?> getPokemonDetail(int id);

  /// Throws if the detail cannot be saved.
  Future<void> savePokemonDetail(CacheEntry<PokemonDetailModel> entry);
}
