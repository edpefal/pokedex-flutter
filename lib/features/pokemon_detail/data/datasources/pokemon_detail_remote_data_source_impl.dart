import '../../../../core/network/api_client.dart';
import '../models/pokemon_detail_model.dart';
import 'pokemon_detail_remote_data_source.dart';

final class PokemonDetailRemoteDataSourceImpl
    implements PokemonDetailRemoteDataSource {
  PokemonDetailRemoteDataSourceImpl({required this._apiClient});

  final ApiClient _apiClient;

  @override
  Future<PokemonDetailModel> getPokemonDetail(int id) async {
    final json = await _apiClient.getJson('pokemon/$id/');
    return PokemonDetailModel.fromJson(json);
  }
}
