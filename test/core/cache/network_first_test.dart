import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/network_first.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';

void main() {
  String? cached;
  var cacheReads = 0;
  var failsOnRead = false;
  var failsOnWrite = false;

  setUp(() {
    cached = null;
    cacheReads = 0;
    failsOnRead = false;
    failsOnWrite = false;
  });

  Future<String> load(Future<String> Function() fetch) {
    return networkFirst<String>(
      fetch: fetch,
      readCache: () async {
        cacheReads++;
        if (failsOnRead) throw StateError('read failed');
        return cached;
      },
      writeCache: (value) async {
        if (failsOnWrite) throw StateError('write failed');
        cached = value;
      },
    );
  }

  Future<String> loadFailing(Object error) => load(() async => throw error);

  final connectionErrors = <(String, Object)>[
    ('no network', const NetworkException()),
    ('a timeout', TimeoutException('slow')),
  ];

  /// The API, or something in the way, did answer.
  final apiErrors = <(String, Object, Failure)>[
    ('a 5xx', const HttpStatusException(503), const ServerFailure(503)),
    ('a 404', const HttpStatusException(404), const NotFoundFailure()),
    ('another 4xx', const HttpStatusException(400), const DataFailure()),
    ('invalid data', const FormatException(), const DataFailure()),
  ];

  group('networkFirst', () {
    test('row 1: gives and saves the response, without reading', () async {
      cached = 'cached';

      expect(await load(() async => 'remote'), 'remote');
      expect(cached, 'remote');
      expect(cacheReads, 0);
    });

    for (final (name, error) in connectionErrors) {
      test('row 2: gives the saved value on $name', () async {
        cached = 'cached';

        expect(await loadFailing(error), 'cached');
        expect(cached, 'cached');
      });

      test('row 3: without a saved value, throws on $name', () {
        expect(loadFailing(error), throwsA(const NetworkFailure()));
      });
    }

    for (final (name, error, failure) in apiErrors) {
      test('row 4: throws on $name, even with a saved value', () async {
        cached = 'cached';

        await expectLater(loadFailing(error), throwsA(failure));
        expect(cacheReads, 0);
        expect(cached, 'cached');
      });
    }

    test('row 5: throws an unknown error, even with a saved value', () {
      cached = 'cached';
      final bug = StateError('bug');

      expect(loadFailing(bug), throwsA(same(bug)));
    });

    test('row 7: throws the Failure if the cache cannot be read', () {
      cached = 'cached';
      failsOnRead = true;

      expect(
        loadFailing(const NetworkException()),
        throwsA(const NetworkFailure()),
      );
    });

    test('row 8: gives the response even if it cannot be saved', () async {
      failsOnWrite = true;

      expect(await load(() async => 'remote'), 'remote');
    });

    test('keeps the original stack trace of a Failure', () async {
      final trace = StackTrace.fromString('original trace');

      try {
        await load(
          () async =>
              Error.throwWithStackTrace(const NetworkException(), trace),
        );
        fail('networkFirst should have thrown');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), trace.toString());
      }
    });
  });
}
