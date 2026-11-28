abstract interface class CacheStore {
  Future<Object?> read(String key);

  Future<void> write(String key, Object value);

  Future<void> delete(String key);

  Future<void> clear();
}
