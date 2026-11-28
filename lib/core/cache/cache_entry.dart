final class CacheEntry<T> {
  const CacheEntry({required this.value, required this.cachedAt});

  final T value;

  final DateTime cachedAt;
}
