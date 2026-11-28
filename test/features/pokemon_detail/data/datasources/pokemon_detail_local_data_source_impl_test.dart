import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_detail/data/datasources/pokemon_detail_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon_detail/data/models/pokemon_detail_model.dart';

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

void main() {
  late FakeCacheStore store;
  late PokemonDetailLocalDataSourceImpl dataSource;

  setUp(() {
    store = FakeCacheStore();
    dataSource = PokemonDetailLocalDataSourceImpl(cacheStore: store);
  });

  test('saves the detail under its id', () async {
    await dataSource.savePokemonDetail(_detail);

    expect(store.values, {'detail:25': _detail});
  });

  test('reads the saved detail', () async {
    await dataSource.savePokemonDetail(_detail);

    expect(await dataSource.getPokemonDetail(25), same(_detail));
  });

  test('returns null when there is no detail for the id', () async {
    await dataSource.savePokemonDetail(_detail);

    expect(await dataSource.getPokemonDetail(26), isNull);
    expect(store.values, hasLength(1));
  });

  test('deletes a value of another type', () async {
    store.values['detail:25'] = 'pikachu';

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

    expect(dataSource.savePokemonDetail(_detail), throwsStateError);
  });
}
