import 'package:hive_ce/hive_ce.dart';

import '../../domain/entities/pokemon_stat.dart';

final class PokemonStatAdapter extends TypeAdapter<PokemonStat> {
  @override
  final int typeId = 4;

  @override
  PokemonStat read(BinaryReader reader) {
    return PokemonStat(
      name: reader.read() as String,
      baseValue: reader.read() as int,
    );
  }

  @override
  void write(BinaryWriter writer, PokemonStat obj) {
    writer
      ..write(obj.name)
      ..write(obj.baseValue);
  }
}
