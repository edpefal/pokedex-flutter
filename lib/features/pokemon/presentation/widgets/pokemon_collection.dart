import 'package:flutter/material.dart';

import '../../../../core/error/failure.dart';
import '../../../../core/layout/breakpoints.dart';
import '../../../pokemon_shared/presentation/formatters/failure_message.dart';
import '../../domain/entities/pokemon_summary.dart';
import '../cubits/pokemon_list_state.dart';
import 'pokemon_card.dart';
import 'pokemon_grid_layout.dart';
import 'pokemon_row.dart';
import 'pokemon_row_layout.dart';

const _loadMoreThreshold = 400.0;

class PokemonCollection extends StatefulWidget {
  const PokemonCollection({
    required this.state,
    required this.onLoadMore,
    required this.onRetry,
    required this.onPokemonTap,
    super.key,
  });

  final PokemonListLoaded state;

  final VoidCallback onLoadMore;

  final VoidCallback onRetry;

  final ValueChanged<PokemonSummary> onPokemonTap;

  @override
  State<PokemonCollection> createState() => _PokemonCollectionState();
}

class _PokemonCollectionState extends State<PokemonCollection> {
  final _controller = ScrollController();

  @override
  void initState() {
    super.initState();
    _controller.addListener(_loadMoreIfNearEnd);
    _checkAfterLayout();
  }

  @override
  void didUpdateWidget(PokemonCollection oldWidget) {
    super.didUpdateWidget(oldWidget);
    _checkAfterLayout();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _checkAfterLayout() {
    WidgetsBinding.instance.addPostFrameCallback((_) => _loadMoreIfNearEnd());
  }

  void _loadMoreIfNearEnd() {
    if (!mounted || !_controller.hasClients) return;
    if (!_controller.position.hasContentDimensions) return;
    if (_controller.position.extentAfter < _loadMoreThreshold) {
      widget.onLoadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.state.items;

    return NotificationListener<ScrollMetricsNotification>(
      onNotification: (_) {
        _checkAfterLayout();
        return false;
      },
      child: LayoutBuilder(
        builder: (context, constraints) => CustomScrollView(
          controller: _controller,
          slivers: [
            SliverPadding(
              padding: pokemonGridPadding,
              sliver: isWideLayout(constraints.maxWidth)
                  ? _PokemonSliverGrid(items: items, onTap: widget.onPokemonTap)
                  : _PokemonSliverRows(
                      items: items,
                      onTap: widget.onPokemonTap,
                    ),
            ),
            SliverToBoxAdapter(
              child: SafeArea(
                top: false,
                child: _LoadMoreFooter(
                  isLoading: widget.state.isLoadingMore,
                  failure: widget.state.loadMoreFailure,
                  onRetry: widget.onRetry,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PokemonSliverGrid extends StatelessWidget {
  const _PokemonSliverGrid({required this.items, required this.onTap});

  final List<PokemonSummary> items;
  final ValueChanged<PokemonSummary> onTap;

  @override
  Widget build(BuildContext context) {
    return SliverGrid.builder(
      gridDelegate: pokemonGridDelegate,
      itemCount: items.length,
      itemBuilder: (context, index) =>
          PokemonCard(pokemon: items[index], onTap: () => onTap(items[index])),
    );
  }
}

class _PokemonSliverRows extends StatelessWidget {
  const _PokemonSliverRows({required this.items, required this.onTap});

  final List<PokemonSummary> items;
  final ValueChanged<PokemonSummary> onTap;

  @override
  Widget build(BuildContext context) {
    return SliverList.separated(
      itemCount: items.length,
      separatorBuilder: (context, index) =>
          const SizedBox(height: pokemonRowSpacing),
      itemBuilder: (context, index) =>
          PokemonRow(pokemon: items[index], onTap: () => onTap(items[index])),
    );
  }
}

class _LoadMoreFooter extends StatelessWidget {
  const _LoadMoreFooter({
    required this.isLoading,
    required this.failure,
    required this.onRetry,
  });

  final bool isLoading;
  final Failure? failure;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Padding(
        padding: EdgeInsets.all(24),
        child: Center(child: CircularProgressIndicator()),
      );
    }

    final failure = this.failure;
    if (failure == null) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Text(failureMessage(failure), textAlign: TextAlign.center),
          const SizedBox(height: 16),
          FilledButton(onPressed: onRetry, child: const Text('Retry')),
        ],
      ),
    );
  }
}
