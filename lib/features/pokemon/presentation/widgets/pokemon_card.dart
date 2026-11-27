import 'package:flutter/material.dart';

import '../../domain/entities/pokemon_summary.dart';
import '../formatters/pokemon_formatters.dart';
import 'pokemon_sprite.dart';

class PokemonCard extends StatelessWidget {
  const PokemonCard({required this.pokemon, super.key});

  final PokemonSummary pokemon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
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
    );
  }
}
