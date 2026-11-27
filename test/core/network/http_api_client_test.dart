import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pokedex/core/network/http_api_client.dart';
import 'package:pokedex/core/network/http_status_exception.dart';
import 'package:pokedex/core/network/network_exception.dart';

void main() {
  HttpApiClient clientThatAnswers(String body, {int statusCode = 200}) {
    return HttpApiClient(
      client: MockClient(
        (_) async => http.Response.bytes(utf8.encode(body), statusCode),
      ),
    );
  }

  group('HttpApiClient.getJson', () {
    test('requests the path relative to the base URL', () async {
      Uri? requested;
      final client = HttpApiClient(
        client: MockClient((request) async {
          requested = request.url;
          return http.Response('{}', 200);
        }),
      );

      await client.getJson('pokemon?limit=20&offset=0');

      expect(
        requested.toString(),
        'https://pokeapi.co/api/v2/pokemon?limit=20&offset=0',
      );
    });

    test('returns the decoded JSON on 200, read as UTF-8', () async {
      final client = clientThatAnswers('{"name":"flabébé"}');

      expect(await client.getJson('pokemon/669'), {'name': 'flabébé'});
    });

    for (final statusCode in [404, 500]) {
      test('throws HttpStatusException on $statusCode', () {
        final client = clientThatAnswers('Not JSON', statusCode: statusCode);

        expect(
          client.getJson('pokemon/1'),
          throwsA(
            isA<HttpStatusException>().having(
              (e) => e.statusCode,
              'statusCode',
              statusCode,
            ),
          ),
        );
      });
    }

    test('throws FormatException on invalid JSON', () {
      final client = clientThatAnswers('{invalid');

      expect(client.getJson('pokemon/1'), throwsFormatException);
    });

    test('throws TypeError when the JSON is not an object', () {
      final client = clientThatAnswers('[1, 2]');

      expect(client.getJson('pokemon/1'), throwsA(isA<TypeError>()));
    });

    test('throws TimeoutException when the response is too slow', () {
      final client = HttpApiClient(
        client: MockClient((_) => Completer<http.Response>().future),
        timeout: const Duration(milliseconds: 10),
      );

      expect(client.getJson('pokemon/1'), throwsA(isA<TimeoutException>()));
    });

    test('turns ClientException into NetworkException', () {
      final client = HttpApiClient(
        client: MockClient((_) async => throw http.ClientException('offline')),
      );

      expect(client.getJson('pokemon/1'), throwsA(isA<NetworkException>()));
    });

    test('turns any other request exception into NetworkException', () {
      final client = HttpApiClient(
        client: MockClient((_) async => throw Exception('handshake failed')),
      );

      expect(client.getJson('pokemon/1'), throwsA(isA<NetworkException>()));
    });

    test('does not convert errors thrown by the request', () {
      final bug = StateError('bug');
      final client = HttpApiClient(client: MockClient((_) async => throw bug));

      expect(client.getJson('pokemon/1'), throwsA(same(bug)));
    });
  });
}
