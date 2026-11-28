import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/no_cache_store.dart';
import 'package:pokedex/core/cache/open_cache_store.dart';

import '../../helpers/fake_cache_store.dart';

void main() {
  group('openCacheStore', () {
    test('keeps the data saved with the current schema version', () async {
      final fake = FakeCacheStore({
        'schemaVersion': cacheSchemaVersion,
        'a': 'data',
      });

      final store = await openCacheStore(() async => fake);

      expect(store, same(fake));
      expect(fake.values, {'schemaVersion': cacheSchemaVersion, 'a': 'data'});
    });

    for (final (name, values) in <(String, Map<String, Object>)>[
      ('there is no saved version', {'a': 'data'}),
      ('the saved version is older', {'schemaVersion': 0, 'a': 'data'}),
      ('the saved version is newer', {'schemaVersion': 99, 'a': 'data'}),
      ('the saved version is not an int', {'schemaVersion': '1', 'a': 'data'}),
    ]) {
      test('clears the cache when $name', () async {
        final fake = FakeCacheStore(values);

        final store = await openCacheStore(() async => fake);

        expect(store, same(fake));
        expect(fake.values, {'schemaVersion': cacheSchemaVersion});
      });
    }

    test('uses NoCacheStore when the store cannot be opened', () async {
      final store = await openCacheStore(
        () async => throw StateError('blocked'),
      );

      expect(store, isA<NoCacheStore>());
    });

    for (final (name, breakStore) in <(String, void Function(FakeCacheStore))>[
      ('the version cannot be read', (fake) => fake.failsOnRead = true),
      ('the old data cannot be cleared', (fake) => fake.failsOnClear = true),
      ('the version cannot be written', (fake) => fake.failsOnWrite = true),
    ]) {
      test('uses NoCacheStore when $name', () async {
        final fake = FakeCacheStore({'schemaVersion': 0, 'a': 'data'});
        breakStore(fake);

        final store = await openCacheStore(() async => fake);

        expect(store, isA<NoCacheStore>());
      });
    }
  });

  group('NoCacheStore', () {
    test('keeps nothing', () async {
      final store = NoCacheStore();

      await store.write('a', 'data');
      await store.delete('a');
      await store.clear();

      expect(await store.read('a'), isNull);
    });
  });
}
