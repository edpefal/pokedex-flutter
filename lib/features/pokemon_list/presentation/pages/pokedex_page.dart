import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../pokemon_shared/presentation/formatters/failure_message.dart';
import '../../../pokemon_shared/presentation/widgets/message_view.dart';
import '../cubits/pokemon_list_cubit.dart';
import '../cubits/pokemon_list_state.dart';
import '../widgets/pokemon_collection.dart';
import '../widgets/pokemon_collection_skeleton.dart';

class PokedexPage extends StatelessWidget {
  const PokedexPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pokédex')),
      body: SafeArea(
        top: false,
        bottom: false,
        child: BlocBuilder<PokemonListCubit, PokemonListState>(
          builder: (context, state) {
            final cubit = context.read<PokemonListCubit>();

            return switch (state) {
              PokemonListLoading() => const PokemonCollectionSkeleton(),
              PokemonListLoaded() => PokemonCollection(
                state: state,
                onLoadMore: cubit.loadMore,
                onRetry: cubit.retryLoadMore,
                onPokemonTap: (pokemon) => context.go('/pokemon/${pokemon.id}'),
              ),
              PokemonListEmpty() => MessageView(
                message: 'No Pokémon found.',
                onRetry: cubit.loadFirstPage,
              ),
              PokemonListError(:final failure) => MessageView(
                message: failureMessage(failure),
                onRetry: cubit.loadFirstPage,
              ),
            };
          },
        ),
      ),
    );
  }
}
