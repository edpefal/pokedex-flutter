import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/error/failure_mapper.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';

void main() {
  Failure map(Object error) => toFailure(error, StackTrace.current);

  group('toFailure', () {
    test('maps NetworkException to NetworkFailure', () {
      expect(map(const NetworkException()), isA<NetworkFailure>());
    });

    test('maps TimeoutException to NetworkFailure', () {
      expect(map(TimeoutException('slow')), isA<NetworkFailure>());
    });

    test('maps 404 to NotFoundFailure', () {
      expect(map(const HttpStatusException(404)), isA<NotFoundFailure>());
    });

    test('maps 5xx to ServerFailure with its status code', () {
      for (final code in [500, 503, 599]) {
        expect(
          map(HttpStatusException(code)),
          isA<ServerFailure>().having((f) => f.statusCode, 'statusCode', code),
        );
      }
    });

    test('maps any other status code to DataFailure', () {
      for (final code in [301, 400, 429]) {
        expect(map(HttpStatusException(code)), isA<DataFailure>());
      }
    });

    test('maps FormatException to DataFailure', () {
      expect(map(const FormatException()), isA<DataFailure>());
    });

    test('maps TypeError to DataFailure', () {
      Object? error;
      try {
        final Object value = 'text';
        value as int;
      } catch (e) {
        error = e;
      }

      expect(map(error!), isA<DataFailure>());
    });

    test('rethrows anything else', () {
      final bug = StateError('bug');

      expect(() => map(bug), throwsA(same(bug)));
    });

    test('keeps the original stack trace when rethrowing', () {
      final originalTrace = StackTrace.fromString('original trace');

      try {
        toFailure(Exception('bug'), originalTrace);
        fail('toFailure should have thrown');
      } on Exception catch (_, stackTrace) {
        expect(stackTrace.toString(), originalTrace.toString());
      }
    });
  });

  group('Failure', () {
    test('compares by type and data', () {
      expect(const ServerFailure(500), const ServerFailure(500));
      expect(const ServerFailure(500), isNot(const ServerFailure(503)));
      expect(const NetworkFailure(), isNot(const DataFailure()));
    });
  });
}
