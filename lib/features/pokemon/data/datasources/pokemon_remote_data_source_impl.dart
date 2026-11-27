import '../../../../core/network/api_client.dart';
import '../models/pokemon_page_model.dart';
import 'pokemon_remote_data_source.dart';

final class PokemonRemoteDataSourceImpl implements PokemonRemoteDataSource {
  PokemonRemoteDataSourceImpl({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<PokemonPageModel> getPokemonPage({
    required int offset,
    required int limit,
  }) async {
    final json = await _apiClient.getJson(
      'pokemon?limit=$limit&offset=$offset',
    );
    return PokemonPageModel.fromJson(json);
  }
}
