import '../entities/pokemon_page.dart';

abstract interface class PokemonRepository {
  /// Throws a `Failure` if the page cannot be loaded.
  Future<PokemonPage> getPokemonPage({required int offset, required int limit});
}
