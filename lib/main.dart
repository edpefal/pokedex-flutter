import 'package:flutter/material.dart';

import 'app.dart';
import 'core/cache/hive_cache_store.dart';
import 'core/cache/open_cache_store.dart';
import 'core/router/app_router.dart';
import 'features/pokemon/data/adapters/register_pokemon_adapters.dart';
import 'injection.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  registerPokemonAdapters();
  final cacheStore = await openCacheStore(openHiveCacheStore);
  configureDependencies(cacheStore: cacheStore);
  runApp(PokedexApp(router: createAppRouter()));
}
