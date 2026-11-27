import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/pokemon/presentation/cubits/pokemon_list_cubit.dart';
import '../../features/pokemon/presentation/pages/pokedex_page.dart';
import '../../injection.dart';
import 'not_found_page.dart';

GoRouter createAppRouter() {
  return GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => BlocProvider(
          create: (_) => getIt<PokemonListCubit>()..loadFirstPage(),
          child: const PokedexPage(),
        ),
      ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}
