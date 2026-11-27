import 'package:flutter/material.dart';

import '../../domain/entities/pokemon_ability.dart';
import '../../domain/entities/pokemon_detail.dart';
import '../formatters/pokemon_detail_formatters.dart';
import '../formatters/pokemon_formatters.dart';
import 'pokemon_sprite.dart';
import 'pokemon_stat_row.dart';
import 'pokemon_type_chip.dart';

const _maxSpriteSize = 240.0;

const _maxContentWidth = 600.0;

class PokemonDetailView extends StatelessWidget {
  const PokemonDetailView({required this.pokemon, super.key});

  final PokemonDetail pokemon;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SingleChildScrollView(
      child: SafeArea(
        top: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: _maxContentWidth),
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(
                        maxWidth: _maxSpriteSize,
                      ),
                      child: AspectRatio(
                        aspectRatio: 1,
                        child: PokemonSprite(url: pokemon.spriteUrl),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    formatPokemonName(pokemon.name),
                    style: textTheme.headlineMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final type in pokemon.types)
                        PokemonTypeChip(type: type),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      Expanded(
                        child: _Measure(
                          label: 'Height',
                          value: formatHeight(pokemon.heightInDecimeters),
                        ),
                      ),
                      Expanded(
                        child: _Measure(
                          label: 'Weight',
                          value: formatWeight(pokemon.weightInHectograms),
                        ),
                      ),
                    ],
                  ),
                  const _SectionTitle('Abilities'),
                  if (pokemon.abilities.isEmpty)
                    const Text('No abilities listed.')
                  else
                    for (final ability in pokemon.abilities)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 2),
                        child: Text(_abilityLabel(ability)),
                      ),
                  const _SectionTitle('Base stats'),
                  for (final stat in pokemon.stats) PokemonStatRow(stat: stat),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  String _abilityLabel(PokemonAbility ability) {
    final name = formatPokemonName(ability.name);
    return ability.isHidden ? '$name (Hidden)' : name;
  }
}

class _Measure extends StatelessWidget {
  const _Measure({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Text(value, style: theme.textTheme.titleLarge),
        Text(
          label,
          style: theme.textTheme.labelMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle(this.title);

  final String title;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 24, bottom: 8),
      child: Text(title, style: Theme.of(context).textTheme.titleMedium),
    );
  }
}
