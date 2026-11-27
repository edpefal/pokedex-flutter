import 'dart:async';

import '../network/http_status_exception.dart';
import '../network/network_exception.dart';
import 'failure.dart';

/// Maps a known exception to a [Failure].
///
/// Anything else is rethrown with [stackTrace], so it still points to where it
/// originated
Failure toFailure(Object error, StackTrace stackTrace) {
  return switch (error) {
    NetworkException() || TimeoutException() => const NetworkFailure(),
    HttpStatusException(statusCode: 404) => const NotFoundFailure(),
    HttpStatusException(:final statusCode)
        when statusCode >= 500 && statusCode < 600 =>
      ServerFailure(statusCode),
    HttpStatusException() => const DataFailure(),
    FormatException() || TypeError() => const DataFailure(),
    _ => Error.throwWithStackTrace(error, stackTrace),
  };
}
