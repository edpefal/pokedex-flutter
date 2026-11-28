import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

/// A pixel art sprite, with a placeholder while it loads or if it fails.
class PokemonSprite extends StatelessWidget {
  const PokemonSprite({required this.url, super.key});

  /// Null for the Pokémon without a sprite: nothing is downloaded.
  final String? url;

  @override
  Widget build(BuildContext context) {
    final url = this.url;
    if (url == null) return const _SpritePlaceholder();

    return CachedNetworkImage(
      imageUrl: url,
      fit: BoxFit.contain,
      // Keeps the pixels sharp when the sprite is scaled up.
      filterQuality: FilterQuality.none,
      placeholder: (context, url) => const _SpritePlaceholder(),
      errorWidget: (context, url, error) => const _SpritePlaceholder(),
    );
  }
}

class _SpritePlaceholder extends StatelessWidget {
  const _SpritePlaceholder();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        Icons.catching_pokemon,
        size: 48,
        color: Theme.of(context).colorScheme.outlineVariant,
      ),
    );
  }
}
