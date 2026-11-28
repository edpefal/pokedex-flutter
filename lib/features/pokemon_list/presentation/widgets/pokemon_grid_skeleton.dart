import 'package:flutter/material.dart';

import 'pokemon_grid_layout.dart';

const _placeholderCount = 20;

/// Static placeholder cards shown while the first page loads.
class PokemonGridSkeleton extends StatelessWidget {
  const PokemonGridSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.surfaceContainerHighest;

    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      padding: pokemonGridPadding,
      gridDelegate: pokemonGridDelegate,
      itemCount: _placeholderCount,
      itemBuilder: (context, index) => DecoratedBox(
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}
