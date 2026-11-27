import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/entities/pokemon_summary.dart';
import '../../domain/usecases/get_pokemon_page.dart';
import 'pokemon_list_state.dart';

const _pageSize = 20;

class PokemonListCubit extends Cubit<PokemonListState> {
  PokemonListCubit({required this._getPokemonPage})
    : super(const PokemonListLoading());

  final GetPokemonPage _getPokemonPage;

  /// Pages already shown. The next offset comes from this and not from the
  /// number of items, which is lower if a duplicate was skipped.
  int _loadedPages = 0;

  /// The state alone cannot tell: it is already loading before the first call.
  bool _isLoadingFirstPage = false;

  Future<void> loadFirstPage() async {
    if (_isLoadingFirstPage) return;
    _isLoadingFirstPage = true;
    emit(const PokemonListLoading());

    try {
      final page = await _getPokemonPage(offset: 0, limit: _pageSize);
      if (isClosed) return;

      _loadedPages = 1;
      emit(
        page.items.isEmpty
            ? const PokemonListEmpty()
            : PokemonListLoaded(items: page.items, hasMore: page.hasMore),
      );
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(PokemonListError(failure));
    } finally {
      _isLoadingFirstPage = false;
    }
  }

  /// Safe to call on every scroll event: it does nothing while a page is
  /// loading, at the end of the list, or after a failure.
  Future<void> loadMore() async {
    final current = state;
    if (current is! PokemonListLoaded ||
        current.isLoadingMore ||
        !current.hasMore ||
        current.loadMoreFailure != null) {
      return;
    }

    final loading = PokemonListLoaded(
      items: current.items,
      hasMore: current.hasMore,
      isLoadingMore: true,
    );
    emit(loading);

    try {
      final page = await _getPokemonPage(
        offset: _loadedPages * _pageSize,
        limit: _pageSize,
      );
      // The list may have been reloaded while we were waiting.
      if (isClosed || !identical(state, loading)) return;

      _loadedPages++;
      emit(
        PokemonListLoaded(
          items: _appendNew(current.items, page.items),
          hasMore: page.hasMore,
        ),
      );
    } on Failure catch (failure) {
      if (isClosed || !identical(state, loading)) return;
      emit(
        PokemonListLoaded(
          items: current.items,
          hasMore: current.hasMore,
          loadMoreFailure: failure,
        ),
      );
    }
  }

  /// Requests again the page that failed.
  Future<void> retryLoadMore() async {
    final current = state;
    if (current is! PokemonListLoaded || current.loadMoreFailure == null) {
      return;
    }

    emit(PokemonListLoaded(items: current.items, hasMore: current.hasMore));
    await loadMore();
  }

  List<PokemonSummary> _appendNew(
    List<PokemonSummary> current,
    List<PokemonSummary> incoming,
  ) {
    final ids = {for (final pokemon in current) pokemon.id};
    return [
      ...current,
      for (final pokemon in incoming)
        if (ids.add(pokemon.id)) pokemon,
    ];
  }
}
