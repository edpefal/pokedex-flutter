import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/cache/cache_entry.dart';
import 'package:pokedex/core/cache/cache_first.dart';
import 'package:pokedex/core/error/failure.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';

final _now = DateTime.utc(2026, 11, 27, 18);

/// A cache with one entry, and an API, that record what happens.
class _Scenario {
  CacheEntry<String>? entry;
  Future<String> Function() api = () async => 'remote';
  bool failsOnRead = false;
  bool failsOnWrite = false;
  DateTime Function() clock = () => _now;

  final log = <String>[];

  /// Saves an entry that is [age] old.
  void cache(Duration age) {
    entry = CacheEntry(value: 'cached', cachedAt: _now.subtract(age));
  }

  Stream<String> load() {
    return cacheFirst<String>(
      readCache: () async {
        if (failsOnRead) throw StateError('read failed');
        return entry;
      },
      fetch: () {
        log.add('fetch');
        return api();
      },
      writeCache: (newEntry) async {
        if (failsOnWrite) throw StateError('write failed');
        log.add('write ${newEntry.value}');
        entry = newEntry;
      },
      now: clock,
    );
  }

  /// Everything the stream gives, in the same log as the calls.
  Future<List<String>> run() async {
    await for (final value in load()) {
      log.add('value $value');
    }
    return log;
  }
}

const _fresh = Duration(hours: 1);
const _expired = Duration(hours: 30);

void main() {
  late _Scenario scenario;

  setUp(() => scenario = _Scenario());

  group('cacheFirst', () {
    test('row 1: gives a fresh entry without asking the API', () async {
      scenario.cache(_fresh);

      expect(await scenario.run(), ['value cached']);
    });

    test('row 2: without an entry, saves and gives the response', () async {
      expect(await scenario.run(), ['fetch', 'write remote', 'value remote']);
      expect(scenario.entry!.cachedAt, _now);
    });

    final knownErrors = <(String, Object, Failure)>[
      ('no network', const NetworkException(), const NetworkFailure()),
      ('a timeout', TimeoutException('slow'), const NetworkFailure()),
      ('a 5xx', const HttpStatusException(503), const ServerFailure(503)),
      ('a 404', const HttpStatusException(404), const NotFoundFailure()),
      ('another 4xx', const HttpStatusException(400), const DataFailure()),
      ('invalid data', const FormatException(), const DataFailure()),
    ];

    for (final (name, error, failure) in knownErrors) {
      test('row 3: without an entry, throws the Failure on $name', () {
        scenario.api = () async => throw error;

        expect(scenario.load(), emitsInOrder([emitsError(failure), emitsDone]));
      });

      // Rows 5 and 6.
      test('gives only the expired entry on $name', () async {
        scenario
          ..cache(_expired)
          ..api = () async => throw error;
        final saved = scenario.entry;

        expect(await scenario.run(), ['value cached', 'fetch']);
        expect(scenario.entry, same(saved));
      });
    }

    test('row 4: gives the expired entry and then the new one', () async {
      scenario.cache(_expired);

      expect(await scenario.run(), [
        'value cached',
        'fetch',
        'write remote',
        'value remote',
      ]);
      expect(scenario.entry!.cachedAt, _now);
    });

    test('gives the expired entry while the API has not answered', () async {
      final response = Completer<String>();
      scenario
        ..cache(_expired)
        ..api = () => response.future;
      final values = StreamIterator(scenario.load());

      expect(await values.moveNext(), isTrue);
      expect(values.current, 'cached');
      expect(response.isCompleted, isFalse);

      response.complete('remote');
      expect(await values.moveNext(), isTrue);
      expect(values.current, 'remote');
      expect(await values.moveNext(), isFalse);
    });

    test('saves the new value even if nobody listens after it', () async {
      scenario.cache(_expired);

      await scenario.load().take(2).drain<void>();

      expect(scenario.entry!.value, 'remote');
    });

    test('saves the response if the listener leaves while waiting', () async {
      final response = Completer<String>();
      final asked = Completer<void>();
      scenario.api = () {
        asked.complete();
        return response.future;
      };
      final subscription = scenario.load().listen((_) {});
      await asked.future;

      final cancelled = subscription.cancel();
      response.complete('remote');
      await cancelled;

      expect(scenario.entry!.value, 'remote');
    });

    test('row 7: throws an unknown error as it is', () {
      final bug = StateError('bug');
      scenario.api = () async => throw bug;

      expect(scenario.load(), emitsInOrder([emitsError(same(bug)), emitsDone]));
    });

    test('row 7: gives the expired entry before the unknown error', () {
      final bug = StateError('bug');
      scenario
        ..cache(_expired)
        ..api = () async => throw bug;

      expect(
        scenario.load(),
        emitsInOrder(['cached', emitsError(same(bug)), emitsDone]),
      );
    });

    test('keeps the original stack trace of a Failure', () async {
      final trace = StackTrace.fromString('original trace');
      scenario.api = () async =>
          Error.throwWithStackTrace(const NetworkException(), trace);

      try {
        await scenario.load().drain<void>();
        fail('the stream should have failed');
      } on Failure catch (_, stackTrace) {
        expect(stackTrace.toString(), trace.toString());
      }
    });

    test('row 9: asks the API when the cache cannot be read', () async {
      scenario
        ..cache(_fresh)
        ..failsOnRead = true;

      expect(await scenario.run(), ['fetch', 'write remote', 'value remote']);
    });

    test('row 10: gives the response even if it cannot be saved', () async {
      scenario.failsOnWrite = true;

      expect(await scenario.run(), ['fetch', 'value remote']);
    });

    group('time to live', () {
      for (final (name, age, isFresh) in <(String, Duration, bool)>[
        ('just saved', Duration.zero, true),
        (
          'just under 24 hours old',
          cacheTtl - const Duration(microseconds: 1),
          true,
        ),
        ('exactly 24 hours old', cacheTtl, false),
        ('dated in the future', const Duration(microseconds: -1), false),
      ]) {
        test('an entry $name is ${isFresh ? 'fresh' : 'expired'}', () async {
          scenario.cache(age);

          final log = await scenario.run();

          expect(log.contains('fetch'), !isFresh);
        });
      }

      test('is 24 hours', () {
        expect(cacheTtl, const Duration(hours: 24));
      });

      test('saves the date in UTC with a local clock', () async {
        scenario.clock = _now.toLocal;

        await scenario.run();

        expect(scenario.entry!.cachedAt.isUtc, isTrue);
        expect(scenario.entry!.cachedAt, _now);
      });
    });
  });
}
