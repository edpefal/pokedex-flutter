import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/network/api_client.dart';
import 'package:pokedex/core/network/http_api_client.dart';
import 'package:pokedex/injection.dart';

void main() {
  tearDown(getIt.reset);

  test('registers HttpApiClient as the ApiClient', () {
    configureDependencies();

    expect(getIt<ApiClient>(), isA<HttpApiClient>());
  });
}
