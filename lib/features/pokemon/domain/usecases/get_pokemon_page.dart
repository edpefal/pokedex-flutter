import '../entities/pokemon_page.dart';
import '../repositories/pokemon_repository.dart';

/// Number of Pokémon in each page.
const pokemonPageSize = 20;

/// Loads one page of the Pokémon list.
class GetPokemonPage {
  GetPokemonPage({required this._repository});

  final PokemonRepository _repository;

  /// Throws a `Failure` if the page cannot be loaded.
  Future<PokemonPage> call({required int offset, int limit = pokemonPageSize}) {
    return _repository.getPokemonPage(offset: offset, limit: limit);
  }
}
