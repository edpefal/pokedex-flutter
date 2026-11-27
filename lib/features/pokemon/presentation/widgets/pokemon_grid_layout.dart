import 'package:flutter/rendering.dart';

/// Shared by the list and its skeleton, so nothing jumps when the data arrives.
const pokemonGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 180,
  mainAxisSpacing: 12,
  crossAxisSpacing: 12,
  childAspectRatio: 0.85,
);

const pokemonGridPadding = EdgeInsets.all(12);
