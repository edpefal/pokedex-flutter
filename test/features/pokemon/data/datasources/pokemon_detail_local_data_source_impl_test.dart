import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_detail_model.dart';

import '../../../../helpers/fake_cache_store.dart';

const _detail = PokemonDetailModel(
  id: 25,
  name: 'pikachu',
  spriteUrl: null,
  height: 4,
  weight: 60,
  types: [],
  abilities: [],
  stats: [],
);
final _cachedAt = DateTime.utc(2026, 11, 27, 18);

void main() {
  late FakeCacheStore store;
  late PokemonDetailLocalDataSourceImpl dataSource;

  setUp(() {
    store = FakeCacheStore();
    dataSource = PokemonDetailLocalDataSourceImpl(cacheStore: store);
  });

  Future<void> save(DateTime cachedAt) {
    return dataSource.savePokemonDetail(
      CacheEntry(value: _detail, cachedAt: cachedAt),
    );
  }

  test('saves the detail and its UTC date under its id', () async {
    await save(_cachedAt.toLocal());

    expect(store.values, {
      'detail:25': {'cachedAt': _cachedAt, 'data': _detail},
    });
  });

  test('reads the saved entry', () async {
    await save(_cachedAt);

    final entry = await dataSource.getPokemonDetail(25);

    expect(entry!.value, same(_detail));
    expect(entry.cachedAt, _cachedAt);
  });

  test('returns null when there is no entry for the id', () async {
    await save(_cachedAt);

    expect(await dataSource.getPokemonDetail(26), isNull);
    expect(store.values, hasLength(1));
  });

  test('deletes an entry with data of another type', () async {
    store.values['detail:25'] = {'cachedAt': _cachedAt, 'data': 'pikachu'};

    expect(await dataSource.getPokemonDetail(25), isNull);
    expect(store.values, isEmpty);
  });

  test('returns null when an unreadable entry cannot be deleted', () async {
    store
      ..failsOnRead = true
      ..failsOnDelete = true;

    expect(await dataSource.getPokemonDetail(25), isNull);
  });

  test('lets a write failure through', () {
    store.failsOnWrite = true;

    expect(save(_cachedAt), throwsStateError);
  });
}
