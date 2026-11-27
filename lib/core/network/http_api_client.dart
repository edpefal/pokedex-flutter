import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import 'api_client.dart';
import 'http_status_exception.dart';
import 'network_exception.dart';

/// [ApiClient] backed by `package:http`.
///
/// Throws [NetworkException], [HttpStatusException], `TimeoutException`,
/// `FormatException` (invalid JSON) or `TypeError` (not a JSON object).
final class HttpApiClient implements ApiClient {
  HttpApiClient({
    required this._client,
    String baseUrl = 'https://pokeapi.co/api/v2/',
    this._timeout = const Duration(seconds: 10),
  }) : _baseUri = Uri.parse(baseUrl);

  final http.Client _client;
  final Uri _baseUri;
  final Duration _timeout;

  @override
  Future<Map<String, dynamic>> getJson(String path) async {
    final response = await _get(_baseUri.resolve(path));

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw HttpStatusException(response.statusCode);
    }

    return jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      return await _client.get(uri).timeout(_timeout);
    } on TimeoutException {
      rethrow;
    } on Exception catch (_, stackTrace) {
      // Not every transport failure is a ClientException: TLS handshake
      // errors, for example, reach us unwrapped.
      Error.throwWithStackTrace(const NetworkException(), stackTrace);
    }
  }
}
