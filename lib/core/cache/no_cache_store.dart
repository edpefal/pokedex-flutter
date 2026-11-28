import 'cache_store.dart';

final class NoCacheStore implements CacheStore {
  @override
  Future<Object?> read(String key) async => null;

  @override
  Future<void> write(String key, Object value) async {}

  @override
  Future<void> delete(String key) async {}

  @override
  Future<void> clear() async {}
}
