import 'package:flutter/material.dart';

import '../../../pokemon_shared/presentation/formatters/pokemon_formatters.dart';
import '../../../pokemon_shared/presentation/widgets/pokemon_sprite.dart';
import '../../domain/entities/pokemon_summary.dart';
import 'pokemon_row_layout.dart';

class PokemonRow extends StatelessWidget {
  const PokemonRow({required this.pokemon, required this.onTap, super.key});

  final PokemonSummary pokemon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: pokemonRowHeight),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            child: Row(
              children: [
                SizedBox.square(
                  dimension: pokemonRowImageSize,
                  child: PokemonSprite(url: pokemon.spriteUrl),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatPokemonName(pokemon.name),
                        style: theme.textTheme.titleMedium,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        formatPokemonNumber(pokemon.id),
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
