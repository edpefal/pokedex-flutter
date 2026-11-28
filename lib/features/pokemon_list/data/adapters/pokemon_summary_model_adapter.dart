import 'package:hive_ce/hive_ce.dart';

import '../models/pokemon_summary_model.dart';

final class PokemonSummaryModelAdapter
    extends TypeAdapter<PokemonSummaryModel> {
  @override
  final int typeId = 1;

  @override
  PokemonSummaryModel read(BinaryReader reader) {
    return PokemonSummaryModel(
      id: reader.read() as int,
      name: reader.read() as String,
    );
  }

  @override
  void write(BinaryWriter writer, PokemonSummaryModel obj) {
    writer
      ..write(obj.id)
      ..write(obj.name);
  }
}
