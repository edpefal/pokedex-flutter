import 'package:flutter/material.dart';

import 'app.dart';
import 'core/cache/hive_cache_store.dart';
import 'core/cache/open_cache_store.dart';
import 'core/router/app_router.dart';
import 'features/pokemon_detail/data/adapters/register_pokemon_detail_adapters.dart';
import 'features/pokemon_list/data/adapters/register_pokemon_list_adapters.dart';
import 'injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerPokemonListAdapters();
  registerPokemonDetailAdapters();
  final cacheStore = await openCacheStore(openHiveCacheStore);
  configureDependencies(cacheStore: cacheStore);
  runApp(PokedexApp(router: createAppRouter()));
}
