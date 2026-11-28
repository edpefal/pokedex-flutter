import '../entities/pokemon_detail.dart';
import '../repositories/pokemon_detail_repository.dart';

class GetPokemonDetail {
  GetPokemonDetail({required this._repository});

  final PokemonDetailRepository _repository;

  Stream<PokemonDetail> call(int id) => _repository.getPokemonDetail(id);
}
