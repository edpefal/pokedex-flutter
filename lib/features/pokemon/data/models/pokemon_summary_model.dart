import '../../domain/entities/pokemon_summary.dart';

const _spriteBaseUrl =
    'https://raw.githubusercontent.com/PokeAPI/sprites/master/sprites/pokemon';

/// An item of the `/pokemon` resource list: `{ name, url }`.
final class PokemonSummaryModel {
  const PokemonSummaryModel({required this.id, required this.name});

  factory PokemonSummaryModel.fromJson(Map<String, dynamic> json) {
    return PokemonSummaryModel(
      id: _idFromUrl(json['url'] as String),
      name: json['name'] as String,
    );
  }

  final int id;
  final String name;

  PokemonSummary toEntity() {
    return PokemonSummary(
      id: id,
      name: name,
      spriteUrl: '$_spriteBaseUrl/$id.png',
    );
  }

  /// The list has no id field: it is the last segment of the resource URL,
  /// for example `.../pokemon/25/`.
  ///
  /// Throws a [FormatException] if that segment is not a number.
  static int _idFromUrl(String url) {
    final segments = Uri.parse(url).pathSegments;
    return int.parse(
      segments.lastWhere((segment) => segment.isNotEmpty, orElse: () => ''),
    );
  }
}
