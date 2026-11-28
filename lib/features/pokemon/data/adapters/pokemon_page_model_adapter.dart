import 'package:hive_ce/hive_ce.dart';

import '../models/pokemon_page_model.dart';
import '../models/pokemon_summary_model.dart';

final class PokemonPageModelAdapter extends TypeAdapter<PokemonPageModel> {
  @override
  final int typeId = 0;

  @override
  PokemonPageModel read(BinaryReader reader) {
    return PokemonPageModel(
      next: reader.read() as String?,
      results: [
        for (final item in reader.read() as List<dynamic>)
          item as PokemonSummaryModel,
      ],
    );
  }

  @override
  void write(BinaryWriter writer, PokemonPageModel obj) {
    writer
      ..write(obj.next)
      ..write(obj.results);
  }
}
