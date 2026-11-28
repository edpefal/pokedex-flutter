import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../features/pokemon_detail/presentation/cubits/pokemon_detail_cubit.dart';
import '../../features/pokemon_detail/presentation/pages/pokemon_detail_route.dart';
import '../../features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart';
import '../../features/pokemon_list/presentation/pages/pokedex_page.dart';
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
        routes: [
          GoRoute(
            path: 'pokemon/:id',
            builder: (context, state) => PokemonDetailRoute(
              rawId: state.pathParameters['id'],
              createCubit: () => getIt<PokemonDetailCubit>(),
            ),
          ),
        ],
      ),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}
