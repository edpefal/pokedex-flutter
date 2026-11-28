import 'cache_entry.dart';
import 'cache_store.dart';

const _cachedAtField = 'cachedAt';
const _dataField = 'data';

/// A [CacheEntry] is saved as a map, so it does not need its own adapter.
extension CacheEntryStorage on CacheStore {
  /// Null if there is no entry for [key], or if it cannot be read: it fails,
  /// or it does not have the expected shape. A bad entry is deleted.
  Future<CacheEntry<T>?> readEntry<T>(String key) async {
    try {
      final saved = await read(key);
      if (saved == null) return null;

      // Any other shape throws here, and is handled below.
      final map = saved as Map<dynamic, dynamic>;
      return CacheEntry(
        value: map[_dataField] as T,
        cachedAt: (map[_cachedAtField] as DateTime).toUtc(),
      );
    } catch (_) {
      // Errors too: a wrong type or a broken adapter throws an Error.
      await _tryDelete(key);
      return null;
    }
  }

  /// Throws if the storage fails.
  Future<void> writeEntry<T>(String key, CacheEntry<T> entry) {
    return write(key, <String, Object?>{
      _cachedAtField: entry.cachedAt.toUtc(),
      _dataField: entry.value,
    });
  }

  Future<void> _tryDelete(String key) async {
    try {
      await delete(key);
    } catch (_) {
      // The entry is treated as missing anyway.
    }
  }
}
