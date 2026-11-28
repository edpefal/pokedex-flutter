import 'cache_store.dart';

extension CacheValueReading on CacheStore {
  /// Null if there is no value for [key], or if it cannot be read: it fails,
  /// or it is not a [T]. A bad value is deleted.
  Future<T?> readValue<T extends Object>(String key) async {
    try {
      // Any other type throws here, and is handled below.
      return await read(key) as T?;
    } catch (_) {
      // Errors too: a wrong type or a broken adapter throws an Error.
      try {
        await delete(key);
      } catch (_) {
        // The value is treated as missing anyway.
      }
      return null;
    }
  }
}
