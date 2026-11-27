import 'package:get_it/get_it.dart';
import 'package:http/http.dart' as http;

import 'core/network/api_client.dart';
import 'core/network/http_api_client.dart';

final getIt = GetIt.instance;

/// Composition root: the only place where concrete implementations are
/// registered, always under their interface.
void configureDependencies() {
  getIt
    ..registerLazySingleton<http.Client>(http.Client.new)
    ..registerLazySingleton<ApiClient>(() => HttpApiClient(client: getIt()));
}
