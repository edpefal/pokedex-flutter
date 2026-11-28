import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/features/pokemon/data/datasources/pokemon_local_data_source_impl.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_page_model.dart';

import '../../../../helpers/fake_cache_store.dart';

const _page = PokemonPageModel(next: 'next-url', results: []);
final _cachedAt = DateTime.utc(2026, 11, 27, 18);

void main() {
  late FakeCacheStore store;
  late PokemonLocalDataSourceImpl dataSource;

  setUp(() {
    store = FakeCacheStore();
    dataSource = PokemonLocalDataSourceImpl(cacheStore: store);
  });

  Future<CacheEntry<PokemonPageModel>?> read() {
    return dataSource.getPokemonPage(offset: 40, limit: 20);
  }

  Future<void> save(DateTime cachedAt) {
    return dataSource.savePokemonPage(
      CacheEntry(value: _page, cachedAt: cachedAt),
      offset: 40,
      limit: 20,
    );
  }

  group('savePokemonPage', () {
    test('saves the page and its date under its offset and limit', () async {
      await save(_cachedAt);

      expect(store.values, {
        'page:40:20': {'cachedAt': _cachedAt, 'data': _page},
      });
    });

    test('saves the date in UTC', () async {
      await save(_cachedAt.toLocal());

      final saved = store.values['page:40:20']! as Map<dynamic, dynamic>;
      expect((saved['cachedAt'] as DateTime).isUtc, isTrue);
      expect(saved['cachedAt'], _cachedAt);
    });

    test('lets a write failure through', () {
      store.failsOnWrite = true;

      expect(save(_cachedAt), throwsStateError);
    });
  });

  group('getPokemonPage', () {
    test('reads the saved entry', () async {
      await save(_cachedAt);

      final entry = await read();

      expect(entry!.value, same(_page));
      expect(entry.cachedAt, _cachedAt);
    });

    test('returns the date in UTC', () async {
      store.values['page:40:20'] = {
        'cachedAt': _cachedAt.toLocal(),
        'data': _page,
      };

      expect((await read())!.cachedAt.isUtc, isTrue);
    });

    test('returns null when there is no entry, without deleting', () async {
      // Deleting would fail, so this also shows that it is not tried.
      store.failsOnDelete = true;

      expect(await read(), isNull);
    });

    test('does not return the entry of another page', () async {
      await save(_cachedAt);

      expect(await dataSource.getPokemonPage(offset: 0, limit: 20), isNull);
    });

    for (final (name, value) in <(String, Object)>[
      ('is not a map', 'text'),
      ('has no date', {'data': _page}),
      ('has a date of another type', {'cachedAt': 'today', 'data': _page}),
      ('has no data', {'cachedAt': _cachedAt}),
      ('has data of another type', {'cachedAt': _cachedAt, 'data': 'page'}),
    ]) {
      test('deletes an entry that $name', () async {
        store.values['page:40:20'] = value;

        expect(await read(), isNull);
        expect(store.values, isEmpty);
      });
    }

    test('deletes an entry that cannot be read', () async {
      await save(_cachedAt);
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
