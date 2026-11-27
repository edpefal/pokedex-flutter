import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../cubits/pokemon_detail_cubit.dart';
import '../formatters/pokemon_id_parser.dart';
import 'pokemon_detail_page.dart';

/// The detail screen for the id in the URL, with its own cubit.
class PokemonDetailRoute extends StatelessWidget {
  const PokemonDetailRoute({
    required this.rawId,
    required this.createCubit,
    super.key,
  });

  final String? rawId;

  final PokemonDetailCubit Function() createCubit;

  @override
  Widget build(BuildContext context) {
    final id = parsePokemonId(rawId);
    if (id == null) return const PokemonDetailPage(id: null);

    return BlocProvider(
      key: ValueKey(id),
      create: (_) => createCubit()..loadDetail(id),
      child: PokemonDetailPage(id: id),
    );
  }
}
