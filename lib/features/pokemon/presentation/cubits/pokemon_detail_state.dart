import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/pokemon_detail.dart';

sealed class PokemonDetailState extends Equatable {
  const PokemonDetailState();

  @override
  List<Object?> get props => [];
}

final class PokemonDetailLoading extends PokemonDetailState {
  const PokemonDetailLoading();
}

final class PokemonDetailLoaded extends PokemonDetailState {
  const PokemonDetailLoaded(this.pokemon);

  final PokemonDetail pokemon;

  @override
  List<Object?> get props => [pokemon];
}

final class PokemonDetailError extends PokemonDetailState {
  const PokemonDetailError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
