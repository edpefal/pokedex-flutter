import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pokedex/app.dart';
import 'package:pokedex/core/router/app_router.dart';
import 'package:pokedex/features/pokemon_list/domain/entities/pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/domain/usecases/get_pokemon_page.dart';
import 'package:pokedex/features/pokemon_list/presentation/cubits/pokemon_list_cubit.dart';
import 'package:pokedex/injection.dart';

class _MockGetPokemonPage extends Mock implements GetPokemonPage {}

void main() {
  setUp(() {
    final getPokemonPage = _MockGetPokemonPage();
    // An empty page, so the test does not load any image.
    when(
      () => getPokemonPage(
        offset: any(named: 'offset'),
        limit: any(named: 'limit'),
      ),
    ).thenAnswer((_) async => const PokemonPage(items: [], hasMore: false));

    getIt.registerFactory(
      () => PokemonListCubit(getPokemonPage: getPokemonPage),
    );
  });
  tearDown(getIt.reset);

  testWidgets('the app starts on the Pokédex screen', (tester) async {
    await tester.pumpWidget(PokedexApp(router: createAppRouter()));
    await tester.pumpAndSettle();

    expect(find.text('Pokédex'), findsOneWidget);
    expect(find.text('No Pokémon found.'), findsOneWidget);
  });
}
