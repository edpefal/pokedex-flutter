import '../models/pokemon_detail_model.dart';

abstract interface class PokemonDetailRemoteDataSource {
  Future<PokemonDetailModel> getPokemonDetail(int id);
}
