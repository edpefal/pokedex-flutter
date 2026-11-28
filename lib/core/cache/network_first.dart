import '../error/failure.dart';
import '../error/failure_mapper.dart';

/// The value from [fetch], which is saved. Without connection, the saved one.
///
/// Any other error is thrown, as a `Failure` if it is known. A failure to read
/// or write the cache is ignored.
Future<T> networkFirst<T>({
  required Future<T> Function() fetch,
  required Future<T?> Function() readCache,
  required Future<void> Function(T value) writeCache,
}) async {
  final T value;
  try {
    value = await fetch();
  } catch (error, stackTrace) {
    final failure = toFailure(error, stackTrace);
    // No connection or a timeout: the only case that uses the cache.
    if (failure is NetworkFailure) {
      try {
        final cached = await readCache();
        if (cached != null) return cached;
      } catch (_) {
        // The failure of the request is the one to report.
      }
    }
    Error.throwWithStackTrace(failure, stackTrace);
  }

  try {
    await writeCache(value);
  } catch (_) {
    // The response is still good.
  }
  return value;
}
