import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_ability_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_detail_model_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_stat_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/register_pokemon_detail_adapters.dart';
import 'package:pokedex/features/pokemon_list/data/adapters/pokemon_page_model_adapter.dart';
import 'package:pokedex/features/pokemon_list/data/adapters/pokemon_summary_model_adapter.dart';
import 'package:pokedex/features/pokemon_list/data/adapters/register_pokemon_list_adapters.dart';

// The features share the numbering of the type ids, so it is checked here.
void main() {
  test('the adapters of all the features use the type ids 0 to 4', () {
    // It throws if two adapters share a type id.
    registerPokemonListAdapters();
    registerPokemonDetailAdapters();

    // The saved data depends on them: they must not change.
    expect(
      [
        PokemonPageModelAdapter().typeId,
        PokemonSummaryModelAdapter().typeId,
        PokemonDetailModelAdapter().typeId,
        PokemonAbilityAdapter().typeId,
        PokemonStatAdapter().typeId,
      ],
      [0, 1, 2, 3, 4],
    );
  });
}
