import 'package:hive_ce/hive_ce.dart';

import '../../domain/entities/pokemon_ability.dart';
import '../../domain/entities/pokemon_stat.dart';
import '../models/pokemon_detail_model.dart';

/// Fields, in order: id, name, spriteUrl, height, weight, types, abilities,
/// stats.
///
/// Changing them or their order requires a new `cacheSchemaVersion`.
final class PokemonDetailModelAdapter extends TypeAdapter<PokemonDetailModel> {
  @override
  final int typeId = 2;

  @override
  PokemonDetailModel read(BinaryReader reader) {
    // Dart evaluates the arguments in the order they are written here.
    return PokemonDetailModel(
      id: reader.read() as int,
      name: reader.read() as String,
      spriteUrl: reader.read() as String?,
      height: reader.read() as int,
      weight: reader.read() as int,
      // Each item is checked now, so wrong data fails inside the cache.
      types: [
        for (final type in reader.read() as List<dynamic>) type as String,
      ],
      abilities: [
        for (final ability in reader.read() as List<dynamic>)
          ability as PokemonAbility,
      ],
      stats: [
        for (final stat in reader.read() as List<dynamic>) stat as PokemonStat,
      ],
    );
  }

  @override
  void write(BinaryWriter writer, PokemonDetailModel obj) {
    writer
      ..write(obj.id)
      ..write(obj.name)
      ..write(obj.spriteUrl)
      ..write(obj.height)
      ..write(obj.weight)
      ..write(obj.types)
      ..write(obj.abilities)
      ..write(obj.stats);
  }
}
