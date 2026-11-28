import '../../../../core/cache/cache_entry.dart';
import '../../../../core/cache/cache_entry_storage.dart';
import '../../../../core/cache/cache_store.dart';
import '../models/pokemon_detail_model.dart';
import 'pokemon_detail_local_data_source.dart';

final class PokemonDetailLocalDataSourceImpl
    implements PokemonDetailLocalDataSource {
  PokemonDetailLocalDataSourceImpl({required this._cacheStore});

  final CacheStore _cacheStore;

  @override
  Future<CacheEntry<PokemonDetailModel>?> getPokemonDetail(int id) {
    return _cacheStore.readEntry<PokemonDetailModel>(_key(id));
  }

  @override
  Future<void> savePokemonDetail(CacheEntry<PokemonDetailModel> entry) {
    return _cacheStore.writeEntry(_key(entry.value.id), entry);
  }

  String _key(int id) => 'detail:$id';
}
