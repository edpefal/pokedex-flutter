import '../../../pokemon_shared/presentation/formatters/pokemon_formatters.dart';

String formatHeight(int decimeters) {
  return '${(decimeters / 10).toStringAsFixed(1)} m';
}

String formatWeight(int hectograms) {
  return '${(hectograms / 10).toStringAsFixed(1)} kg';
}

String formatStatLabel(String name) {
  return switch (name) {
    'hp' => 'HP',
    'special-attack' => 'Sp. Attack',
    'special-defense' => 'Sp. Defense',
    _ => formatPokemonName(name),
  };
}
