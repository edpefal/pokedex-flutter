import 'package:flutter/material.dart';

import '../../../../core/layout/breakpoints.dart';
import 'pokemon_grid_skeleton.dart';
import 'pokemon_row_skeleton.dart';

class PokemonCollectionSkeleton extends StatelessWidget {
  const PokemonCollectionSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => isWideLayout(constraints.maxWidth)
          ? const PokemonGridSkeleton()
          : const PokemonRowSkeleton(),
    );
  }
}
