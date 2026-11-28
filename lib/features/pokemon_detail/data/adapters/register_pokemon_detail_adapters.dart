import 'package:hive_ce/hive_ce.dart';

import 'pokemon_ability_adapter.dart';
import 'pokemon_detail_model_adapter.dart';
import 'pokemon_stat_adapter.dart';

/// Must be called once, before the cache is opened.
///
/// The type ids identify the saved data: they are never changed or reused,
/// and all the features share their numbering.
void registerPokemonDetailAdapters() {
  Hive
    ..registerAdapter(PokemonDetailModelAdapter())
    ..registerAdapter(PokemonAbilityAdapter())
    ..registerAdapter(PokemonStatAdapter());
}
