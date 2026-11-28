import '../../../../core/cache/cache_store.dart';
import '../../../../core/cache/cache_value_reading.dart';
import '../models/pokemon_page_model.dart';
import 'pokemon_local_data_source.dart';

final class PokemonLocalDataSourceImpl implements PokemonLocalDataSource {
  PokemonLocalDataSourceImpl({required this._cacheStore});

  final CacheStore _cacheStore;

  @override
  Future<PokemonPageModel?> getPokemonPage({
    required int offset,
    required int limit,
  }) {
    return _cacheStore.readValue<PokemonPageModel>(_key(offset, limit));
  }

  @override
  Future<void> savePokemonPage(
    PokemonPageModel page, {
    required int offset,
    required int limit,
  }) {
    return _cacheStore.write(_key(offset, limit), page);
  }

  String _key(int offset, int limit) => 'page:$offset:$limit';
}
