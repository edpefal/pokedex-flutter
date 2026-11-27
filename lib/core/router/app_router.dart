import 'package:go_router/go_router.dart';

import '../../features/pokemon/presentation/pages/pokedex_page.dart';
import 'not_found_page.dart';

GoRouter createAppRouter() {
  return GoRouter(
    routes: [
      GoRoute(path: '/', builder: (context, state) => const PokedexPage()),
    ],
    errorBuilder: (context, state) => const NotFoundPage(),
  );
}
