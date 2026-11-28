import 'package:pokedex/core/cache/cache_store.dart';

/// An in-memory [CacheStore] whose operations can be made to fail.
final class FakeCacheStore implements CacheStore {
  FakeCacheStore([Map<String, Object>? values]) : values = {...?values};

  final Map<String, Object> values;

  bool failsOnRead = false;
  bool failsOnWrite = false;
  bool failsOnDelete = false;
  bool failsOnClear = false;

  @override
  Future<Object?> read(String key) async {
    if (failsOnRead) throw StateError('read failed');
    return values[key];
  }

  @override
  Future<void> write(String key, Object value) async {
    if (failsOnWrite) throw StateError('write failed');
    values[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    if (failsOnDelete) throw StateError('delete failed');
    values.remove(key);
  }

  @override
  Future<void> clear() async {
    if (failsOnClear) throw StateError('clear failed');
    values.clear();
  }
}
