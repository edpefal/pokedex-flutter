import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_list/data/datasources/pokemon_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon_list/data/models/pokemon_page_model.dart';

import '../../../../helpers/fake_cache_store.dart';

const _page = PokemonPageModel(next: 'next-url', results: []);

void main() {
  late FakeCacheStore store;
  late PokemonLocalDataSourceImpl dataSource;

  setUp(() {
    store = FakeCacheStore();
    dataSource = PokemonLocalDataSourceImpl(cacheStore: store);
  });

  Future<PokemonPageModel?> read() {
    return dataSource.getPokemonPage(offset: 40, limit: 20);
  }

  Future<void> save() {
    return dataSource.savePokemonPage(_page, offset: 40, limit: 20);
  }

  group('savePokemonPage', () {
    test('saves the page under its offset and limit', () async {
      await save();

      expect(store.values, {'page:40:20': _page});
    });

    test('lets a write failure through', () {
      store.failsOnWrite = true;

      expect(save(), throwsStateError);
    });
  });

  group('getPokemonPage', () {
    test('reads the saved page', () async {
      await save();

      expect(await read(), same(_page));
    });

    test('returns null when there is no page, without deleting', () async {
      // Deleting would fail, so this also shows that it is not tried.
      store.failsOnDelete = true;

      expect(await read(), isNull);
    });

    test('does not return another page', () async {
      await save();

      expect(await dataSource.getPokemonPage(offset: 0, limit: 20), isNull);
    });

    test('deletes a value of another type', () async {
      store.values['page:40:20'] = 'text';

      expect(await read(), isNull);
      expect(store.values, isEmpty);
    });

    test('deletes an entry that cannot be read', () async {
      await save();
      store.failsOnRead = true;

      expect(await read(), isNull);
      expect(store.values, isEmpty);
    });

    test('returns null when the bad entry cannot be deleted', () async {
      store.values['page:40:20'] = 'text';
      store.failsOnDelete = true;

      expect(await read(), isNull);
    });
  });
}
