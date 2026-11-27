abstract interface class ApiClient {
  /// Fetches the JSON object at [path], relative to the base URL,
  /// for example `pokemon?limit=20&offset=0`.
  Future<Map<String, dynamic>> getJson(String path);
}
