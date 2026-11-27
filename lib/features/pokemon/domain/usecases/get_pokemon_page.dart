import '../entities/pokemon_page.dart';
import '../repositories/pokemon_repository.dart';

const _defaultPageSize = 20;

/// Loads one page of the Pokémon list.
class GetPokemonPage {
  GetPokemonPage({required this._repository});

  final PokemonRepository _repository;

  /// Throws a `Failure` if the page cannot be loaded.
  Future<PokemonPage> call({
    required int offset,
    int limit = _defaultPageSize,
  }) {
    return _repository.getPokemonPage(offset: offset, limit: limit);
  }
}
