import '../../../../core/cache/cache_entry.dart';
import '../../../../core/cache/cache_entry_storage.dart';
import '../../../../core/cache/cache_store.dart';
import '../models/pokemon_page_model.dart';
import 'pokemon_local_data_source.dart';

final class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  PokemonLocalDataSourceImpl({required this._cacheStore});

  final CacheStore _cacheStore;

  @override
  Future<CacheEntry<PokemonPageModel>?> getPokemonPage({
    required int offset,
    required int limit,
  }) {
    return _cacheStore.readEntry<PokemonPageModel>(_key(offset, limit));
  }

  @override
  Future<void> savePokemonPage(
    CacheEntry<PokemonPageModel> entry, {
    required int offset,
    required int limit,
  }) {
    return _cacheStore.writeEntry(_key(offset, limit), entry);
  }

  String _key(int offset, int limit) => 'page:$offset:$limit';
}
