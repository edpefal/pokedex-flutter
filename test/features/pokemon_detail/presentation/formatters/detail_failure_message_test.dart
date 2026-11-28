import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon_detail/presentation/formatters/detail_failure_message.dart';

void main() {
  group('detailFailureMessage', () {
    const messages = <(Failure, String)>[
      (NotFoundFailure(), 'This Pokémon doesn’t exist.'),
      (NetworkFailure(), 'Check your connection and try again.'),
      (ServerFailure(503), 'The server is having problems. Try again later.'),
      (DataFailure(), 'We couldn’t read the data.'),
    ];

    for (final (failure, message) in messages) {
      test('explains a ${failure.runtimeType}', () {
        expect(detailFailureMessage(failure), message);
      });
    }
  });
}
