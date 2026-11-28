import 'package:flutter/material.dart';

import '../../../pokemon_shared/presentation/formatters/pokemon_formatters.dart';
import '../../../pokemon_shared/presentation/widgets/pokemon_sprite.dart';
import '../../domain/entities/pokemon_summary.dart';

class PokemonCard extends StatelessWidget {
  const PokemonCard({required this.pokemon, required this.onTap, super.key});

  final PokemonSummary pokemon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      // Keeps the ripple inside the rounded corners.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(8),
          child: Column(
            children: [
              Expanded(child: PokemonSprite(url: pokemon.spriteUrl)),
              Text(
                formatPokemonNumber(pokemon.id),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              Text(
                formatPokemonName(pokemon.name),
                style: theme.textTheme.titleSmall,
                textAlign: TextAlign.center,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
