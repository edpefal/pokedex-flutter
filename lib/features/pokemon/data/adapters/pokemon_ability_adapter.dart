import 'package:hive_ce/hive_ce.dart';

import '../../domain/entities/pokemon_ability.dart';

final class PokemonAbilityAdapter extends TypeAdapter<PokemonAbility> {
  @override
  final int typeId = 3;

  @override
  PokemonAbility read(BinaryReader reader) {
    return PokemonAbility(
      name: reader.read() as String,
      isHidden: reader.read() as bool,
    );
  }

  @override
  void write(BinaryWriter writer, PokemonAbility obj) {
    writer
      ..write(obj.name)
      ..write(obj.isHidden);
  }
}
