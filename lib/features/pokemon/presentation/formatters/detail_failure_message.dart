import '../../../../core/error/failure.dart';
import '../../../pokemon_shared/presentation/formatters/failure_message.dart';

String detailFailureMessage(Failure failure) {
  return switch (failure) {
    NotFoundFailure() => 'This Pokémon doesn’t exist.',
    NetworkFailure() ||
    ServerFailure() ||
    DataFailure() => failureMessage(failure),
  };
}
