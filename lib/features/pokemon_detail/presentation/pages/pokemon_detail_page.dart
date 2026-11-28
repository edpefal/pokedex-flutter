import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/error/failure.dart';
import '../../../pokemon_shared/presentation/formatters/pokemon_formatters.dart';
import '../../../pokemon_shared/presentation/widgets/message_view.dart';
import '../cubits/pokemon_detail_cubit.dart';
import '../cubits/pokemon_detail_state.dart';
import '../formatters/detail_failure_message.dart';
import '../widgets/pokemon_detail_view.dart';

class PokemonDetailPage extends StatelessWidget {
  const PokemonDetailPage({required this.id, super.key});

  final int? id;

  @override
  Widget build(BuildContext context) {
    final id = this.id;

    return Scaffold(
      appBar: AppBar(
        title: Text(id == null ? 'Pokédex' : formatPokemonNumber(id)),
      ),
      body: id == null ? const _InvalidIdView() : _DetailBody(id: id),
    );
  }
}

class _InvalidIdView extends StatelessWidget {
  const _InvalidIdView();

  @override
  Widget build(BuildContext context) {
    return MessageView(
      message: detailFailureMessage(const NotFoundFailure()),
      onBack: () => context.go('/'),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.id});

  final int id;

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<PokemonDetailCubit, PokemonDetailState>(
      builder: (context, state) => switch (state) {
        PokemonDetailLoading() => const Center(
          child: CircularProgressIndicator(),
        ),
        PokemonDetailLoaded(:final pokemon) => PokemonDetailView(
          pokemon: pokemon,
        ),
        PokemonDetailError(:final failure) => MessageView(
          message: detailFailureMessage(failure),
          onRetry: failure is NotFoundFailure
              ? null
              : () => context.read<PokemonDetailCubit>().loadDetail(id),
          onBack: () => context.go('/'),
        ),
      },
    );
  }
}
