import 'package:equatable/equatable.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/pokemon_summary.dart';

sealed class PokemonListState extends Equatable {
  const PokemonListState();

  @override
  List<Object?> get props => [];
}

final class PokemonListLoading extends PokemonListState {
  const PokemonListLoading();
}

final class PokemonListLoaded extends PokemonListState {
  const PokemonListLoaded({
    required this.items,
    required this.hasMore,
    this.isLoadingMore = false,
    this.loadMoreFailure,
  });

  final List<PokemonSummary> items;
  final bool hasMore;
  final bool isLoadingMore;
  final Failure? loadMoreFailure;

  @override
  List<Object?> get props => [items, hasMore, isLoadingMore, loadMoreFailure];
}

final class PokemonListEmpty extends PokemonListState {
  const PokemonListEmpty();
}

final class PokemonListError extends PokemonListState {
  const PokemonListError(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
