import 'package:equatable/equatable.dart';

final class PokemonAbility extends Equatable {
  const PokemonAbility({required this.name, required this.isHidden});

  /// As it comes from the API, for example `lightning-rod`.
  final String name;
  final bool isHidden;

  @override
  List<Object?> get props => [name, isHidden];
}
