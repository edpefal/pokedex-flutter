import 'package:equatable/equatable.dart';

import 'pokemon_summary.dart';

final class PokemonPage extends Equatable {
  const PokemonPage({required this.items, required this.hasMore});

  final List<PokemonSummary> items;
  final bool hasMore;

  @override
  List<Object?> get props => [items, hasMore];
}
