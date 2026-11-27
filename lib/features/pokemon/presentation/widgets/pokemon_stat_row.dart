import 'package:flutter/material.dart';

import '../../domain/entities/pokemon_stat.dart';
import '../formatters/pokemon_detail_formatters.dart';

const _maxBaseStat = 255;

class PokemonStatRow extends StatelessWidget {
  const PokemonStatRow({required this.stat, super.key});

  final PokemonStat stat;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: Text(formatStatLabel(stat.name))),
              Text('${stat.baseValue}'),
            ],
          ),
          const SizedBox(height: 4),
          LinearProgressIndicator(
            value: (stat.baseValue / _maxBaseStat).clamp(0, 1),
            minHeight: 8,
            borderRadius: BorderRadius.circular(4),
          ),
        ],
      ),
    );
  }
}
