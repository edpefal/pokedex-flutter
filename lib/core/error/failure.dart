import 'package:equatable/equatable.dart';

/// An error the presentation layer knows how to handle.
sealed class Failure extends Equatable {
  const Failure();

  @override
  List<Object?> get props => [];
}

/// No connection, timeout or network error.
final class NetworkFailure extends Failure {
  const NetworkFailure();
}

/// The server responded with a 5xx.
final class ServerFailure extends Failure {
  const ServerFailure(this.statusCode);

  final int statusCode;

  @override
  List<Object?> get props => [statusCode];
}

/// The resource does not exist (404).
final class NotFoundFailure extends Failure {
  const NotFoundFailure();
}

/// Any other 4xx, or invalid or unexpectedly shaped data.
final class DataFailure extends Failure {
  const DataFailure();
}
