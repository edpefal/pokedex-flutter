import '../entities/pokemon_detail.dart';

abstract interface class PokemonDetailRepository {
  Stream<PokemonDetail> getPokemonDetail(int id);
}
