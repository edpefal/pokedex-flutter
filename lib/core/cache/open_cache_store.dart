import 'cache_store.dart';
import 'no_cache_store.dart';

const cacheSchemaVersion = 1;

const _schemaVersionKey = 'schemaVersion';

/// It never throws: if anything fails it returns a [NoCacheStore], so data in
/// another format is never read and the app works without a cache.
Future<CacheStore> openCacheStore(Future<CacheStore> Function() open) async {
  try {
    final store = await open();

    if (await store.read(_schemaVersionKey) != '$cacheSchemaVersion') {
      await store.clear();
      await store.write(_schemaVersionKey, '$cacheSchemaVersion');
    }
    return store;
  } catch (_) {
    // Errors too: a broken cache must never stop the app from starting.
    return NoCacheStore();
  }
}
