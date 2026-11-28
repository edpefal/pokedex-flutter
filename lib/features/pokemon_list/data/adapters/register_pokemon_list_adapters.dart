import 'package:hive_ce/hive_ce.dart';

import 'pokemon_page_model_adapter.dart';
import 'pokemon_summary_model_adapter.dart';

/// Must be called once, before the cache is opened.
///
/// The type ids identify the saved data: they are never changed or reused,
/// and all the features share their numbering.
void registerPokemonListAdapters() {
  Hive
    ..registerAdapter(PokemonPageModelAdapter())
    ..registerAdapter(PokemonSummaryModelAdapter());
}
