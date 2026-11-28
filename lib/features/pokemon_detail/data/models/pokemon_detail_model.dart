import '../../domain/entities/pokemon_ability.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../../domain/entities/pokemon_stat.dart';

final class PokemonDetailModel {
  const PokemonDetailModel({
    required this.id,
    required this.name,
    required this.spriteUrl,
    required this.height,
    required this.weight,
    required this.types,
    required this.abilities,
    required this.stats,
  });

  factory PokemonDetailModel.fromJson(Map<String, dynamic> json) {
    final sprites = json['sprites'] as Map<String, dynamic>;

    return PokemonDetailModel(
      id: json['id'] as int,
      name: json['name'] as String,
      spriteUrl: sprites['front_default'] as String?,
      height: json['height'] as int,
      weight: json['weight'] as int,
      types: [
        for (final type in _sortedBySlot(json['types'])) _nameOf(type['type']),
      ],
      abilities: [
        for (final ability in _sortedBySlot(json['abilities']))
          PokemonAbility(
            name: _nameOf(ability['ability']),
            isHidden: ability['is_hidden'] as bool,
          ),
      ],
      stats: [
        for (final stat in _objects(json['stats']))
          PokemonStat(
            name: _nameOf(stat['stat']),
            baseValue: stat['base_stat'] as int,
          ),
      ],
    );
  }

  final int id;
  final String name;
  final String? spriteUrl;

  final int height;

  final int weight;
  final List<String> types;
  final List<PokemonAbility> abilities;
  final List<PokemonStat> stats;

  PokemonDetail toEntity() {
    return PokemonDetail(
      id: id,
      name: name,
      spriteUrl: spriteUrl,
      heightInDecimeters: height,
      weightInHectograms: weight,
      types: types,
      abilities: abilities,
      stats: stats,
    );
  }

  static List<Map<String, dynamic>> _objects(Object? json) {
    return [
      for (final item in json as List<dynamic>) item as Map<String, dynamic>,
    ];
  }

  static List<Map<String, dynamic>> _sortedBySlot(Object? json) {
    return _objects(json)
      ..sort((a, b) => (a['slot'] as int).compareTo(b['slot'] as int));
  }

  static String _nameOf(Object? resource) {
    return (resource as Map<String, dynamic>)['name'] as String;
  }
}
