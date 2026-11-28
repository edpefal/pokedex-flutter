import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failure.dart';
import '../../domain/usecases/get_pokemon_detail.dart';
import 'pokemon_detail_state.dart';

class PokemonDetailCubit extends Cubit<PokemonDetailState> {
  PokemonDetailCubit({required this._getPokemonDetail})
    : super(const PokemonDetailLoading());

  final GetPokemonDetail _getPokemonDetail;

  bool _isLoading = false;

  Future<void> loadDetail(int id) async {
    if (_isLoading) return;
    _isLoading = true;
    emit(const PokemonDetailLoading());

    try {
      await for (final pokemon in _getPokemonDetail(id)) {
        if (isClosed) return;
        emit(PokemonDetailLoaded(pokemon));
      }
    } on Failure catch (failure) {
      if (isClosed) return;
      emit(PokemonDetailError(failure));
    } finally {
      _isLoading = false;
    }
  }
}
