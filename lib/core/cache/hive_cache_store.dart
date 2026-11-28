import 'package:hive_ce_flutter/hive_ce_flutter.dart';

import 'cache_store.dart';

const _boxName = 'pokemon_cache';

final class HiveCacheStore implements CacheStore {
  HiveCacheStore({required this._box});

  final LazyBox<Object?> _box;

  @override
  Future<Object?> read(String key) => _box.get(key);

  @override
  Future<void> write(String key, Object value) => _box.put(key, value);

  @override
  Future<void> delete(String key) => _box.delete(key);

  @override
  Future<void> clear() async {
    await _box.clear();
  }
}

/// The adapters must be registered before.
Future<CacheStore> openHiveCacheStore() async {
  await Hive.initFlutter();
  return HiveCacheStore(box: await Hive.openLazyBox<Object?>(_boxName));
}
