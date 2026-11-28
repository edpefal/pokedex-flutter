import '../../../../core/cache/cache_store.dart';
import '../../../../core/cache/cache_value_reading.dart';
import '../models/pokemon_detail_model.dart';
import 'pokemon_detail_local_data_source.dart';

final class PokemonDetailLocalDataSourceImpl
    implements PokemonDetailLocalDataSource {
  PokemonDetailLocalDataSourceImpl({required this._cacheStore});

  final CacheStore _cacheStore;

  @override
  Future<PokemonDetailModel?> getPokemonDetail(int id) {
    return _cacheStore.readValue<PokemonDetailModel>(_key(id));
  }

  @override
  Future<void> savePokemonDetail(PokemonDetailModel detail) {
    return _cacheStore.write(_key(detail.id), detail);
  }

  String _key(int id) => 'detail:$id';
}
