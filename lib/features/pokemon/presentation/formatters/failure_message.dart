import '../../../../core/error/failure.dart';

/// The text shown to the user for [failure].
String failureMessage(Failure failure) {
  // No wildcard: a new kind of failure must not compile without its message.
  return switch (failure) {
    NetworkFailure() => 'Check your connection and try again.',
    ServerFailure() => 'The server is having problems. Try again later.',
    NotFoundFailure() => 'We couldn’t find that data.',
    DataFailure() => 'We couldn’t read the data.',
  };
}
