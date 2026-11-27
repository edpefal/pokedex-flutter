/// `25` becomes `#0025`.
String formatPokemonNumber(int id) => '#${id.toString().padLeft(4, '0')}';

/// `mr-mime` becomes `Mr Mime`.
String formatPokemonName(String name) {
  return name
      .split('-')
      .where((word) => word.isNotEmpty)
      .map((word) => '${word[0].toUpperCase()}${word.substring(1)}')
      .join(' ');
}
