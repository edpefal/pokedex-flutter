import 'package:equatable/equatable.dart';

import 'pokemon_ability.dart';
import 'pokemon_stat.dart';

final class PokemonDetail extends Equatable {
  const PokemonDetail({
    required this.id,
    required this.name,
    required this.spriteUrl,
    required this.heightInDecimeters,
    required this.weightInHectograms,
    required this.types,
    required this.abilities,
    required this.stats,
  });

  final int id;
  final String name;

  /// Some forms have no sprite.
  final String? spriteUrl;
  final int heightInDecimeters;
  final int weightInHectograms;
  final List<String> types;
  final List<PokemonAbility> abilities;
  final List<PokemonStat> stats;

  @override
  List<Object?> get props => [
    id,
    name,
    spriteUrl,
    heightInDecimeters,
    weightInHectograms,
    types,
    abilities,
    stats,
  ];
}
