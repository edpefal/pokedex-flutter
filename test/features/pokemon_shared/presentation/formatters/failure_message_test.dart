import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/features/pokemon_shared/presentation/formatters/failure_message.dart';

void main() {
  group('failureMessage', () {
    test('asks to check the connection on a network failure', () {
      expect(
        failureMessage(const NetworkFailure()),
        'Check your connection and try again.',
      );
    });

    test('blames the server on a server failure', () {
      expect(
        failureMessage(const ServerFailure(503)),
        'The server is having problems. Try again later.',
      );
    });

    test('says the data was not found', () {
      expect(
        failureMessage(const NotFoundFailure()),
        'We couldn’t find that data.',
      );
    });

    test('says the data could not be read', () {
      expect(failureMessage(const DataFailure()), 'We couldn’t read the data.');
    });
  });
}
