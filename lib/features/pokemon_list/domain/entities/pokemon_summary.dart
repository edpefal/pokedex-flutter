import 'package:equatable/equatable.dart';

final class PokemonSummary extends Equatable {
  const PokemonSummary({
    required this.id,
    required this.name,
    required this.spriteUrl,
  });

  final int id;
  final String name;
  final String spriteUrl;

  @override
  List<Object?> get props => [id, name, spriteUrl];
}
