/// The server responded with a non-2xx status code.
class HttpStatusException implements Exception {
  const HttpStatusException(this.statusCode);

  final int statusCode;
}
