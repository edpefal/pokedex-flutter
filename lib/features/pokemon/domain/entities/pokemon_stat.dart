import 'package:equatable/equatable.dart';

final class PokemonStat extends Equatable {
  const PokemonStat({required this.name, required this.baseValue});

  final String name;
  final int baseValue;

  @override
  List<Object?> get props => [name, baseValue];
}
