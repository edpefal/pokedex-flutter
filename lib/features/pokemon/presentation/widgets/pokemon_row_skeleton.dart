import 'package:flutter/material.dart';

import 'pokemon_grid_layout.dart';
import 'pokemon_row_layout.dart';

const _placeholderCount = 20;

class PokemonRowSkeleton extends StatelessWidget {
  const PokemonRowSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;

    return ListView.separated(
      physics: const NeverScrollableScrollPhysics(),
      padding: pokemonGridPadding,
      itemCount: _placeholderCount,
      separatorBuilder: (context, index) =>
          const SizedBox(height: pokemonRowSpacing),
      itemBuilder: (context, index) => SizedBox(
        height: pokemonRowHeight,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      ),
    );
  }
}
