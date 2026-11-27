import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/app.dart';
import 'package:pokedex/core/router/app_router.dart';

void main() {
  testWidgets('the app starts on the Pokédex screen', (tester) async {
    await tester.pumpWidget(PokedexApp(router: createAppRouter()));
    await tester.pumpAndSettle();

    expect(find.text('Pokédex'), findsOneWidget);
  });
}
