import 'package:hive_ce/hive_ce.dart';

import 'pokemon_ability_adapter.dart';
import 'pokemon_detail_model_adapter.dart';
import 'pokemon_page_model_adapter.dart';
import 'pokemon_stat_adapter.dart';
import 'pokemon_summary_model_adapter.dart';

void registerPokemonAdapters() {
  Hive
    ..registerAdapter(PokemonPageModelAdapter())
    ..registerAdapter(PokemonSummaryModelAdapter())
    ..registerAdapter(PokemonDetailModelAdapter())
    ..registerAdapter(PokemonAbilityAdapter())
    ..registerAdapter(PokemonStatAdapter());
}
