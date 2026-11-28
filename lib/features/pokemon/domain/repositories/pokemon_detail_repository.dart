import '../entities/pokemon_detail.dart';

abstract interface class PokemonDetailRepository {
  Future<PokemonDetail> getPokemonDetail(int id);
}
