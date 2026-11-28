import '../error/failure_mapper.dart';
import 'cache_entry.dart';

/// The current date. It is injected so tests do not have to wait.
typedef Clock = DateTime Function();

/// How long a cached value is used without asking the API again.
const cacheTtl = Duration(hours: 24);

/// Gives the cached value, the one from [fetch], or both:
///
/// - A fresh entry is given alone, without calling [fetch].
/// - An expired one is given right away, and then the new value if [fetch]
///   works. If it fails with a known error, the stream just ends.
/// - Without an entry, it gives the new value or fails with a `Failure`.
///
/// An unknown error from [fetch] is always thrown, because it is a bug. A
/// failure to read or write the cache is ignored.
Stream<T> cacheFirst<T>({
  required Future<CacheEntry<T>?> Function() readCache,
  required Future<T> Function() fetch,
  required Future<void> Function(CacheEntry<T> entry) writeCache,
  required Clock now,
}) async* {
  CacheEntry<T>? cached;
  try {
    cached = await readCache();
  } catch (_) {
    // The same as not having an entry.
  }

  if (cached != null) {
    yield cached.value;
    if (_isFresh(cached, now())) return;
  }

  final T value;
  try {
    value = await fetch();
  } catch (error, stackTrace) {
    // It throws the error itself if it is unknown, even with a cached value.
    final failure = toFailure(error, stackTrace);
    if (cached != null) return;
    Error.throwWithStackTrace(failure, stackTrace);
  }

  // Saved before it is given: the listener may leave as soon as it gets it.
  try {
    await writeCache(CacheEntry(value: value, cachedAt: now().toUtc()));
  } catch (_) {
    // The response is still good.
  }
  yield value;
}

/// An entry dated in the future, after the device clock changed, is expired.
bool _isFresh(CacheEntry<Object?> entry, DateTime now) {
  final age = now.difference(entry.cachedAt);
  return !age.isNegative && age < cacheTtl;
}
