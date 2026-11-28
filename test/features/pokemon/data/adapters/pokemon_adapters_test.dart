// Hive has no public way to serialize in memory, without a box on disk.
// ignore_for_file: implementation_imports

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:hive_ce/src/binary/binary_reader_impl.dart';
import 'package:hive_ce/src/binary/binary_writer_impl.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_page_model_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_summary_model_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/register_pokemon_adapters.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_page_model.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_summary_model.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_ability_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_detail_model_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/pokemon_stat_adapter.dart';
import 'package:pokedex/features/pokemon_detail/data/adapters/register_pokemon_detail_adapters.dart';

final _registry = Hive as TypeRegistry;

/// Turns [value] into bytes and back, as saving and reading it would do.
Object? _roundTrip(Object value) {
  final writer = BinaryWriterImpl(_registry)..write(value);
  return BinaryReaderImpl(writer.toBytes(), _registry).read();
}

/// A reader over [fields] written one after another, as an adapter does.
BinaryReader _readerOf(List<Object?> fields) {
  final writer = BinaryWriterImpl(_registry);
  fields.forEach(writer.write);
  return BinaryReaderImpl(writer.toBytes(), _registry);
}

const _summary = PokemonSummaryModel(id: 25, name: 'pikachu');

void main() {
  // It throws if two adapters share a typeId.
  setUpAll(() {
    registerPokemonAdapters();
    registerPokemonDetailAdapters();
  });

  test('each adapter has its own typeId, which must not change', () {
    expect(
      [
        PokemonPageModelAdapter().typeId,
        PokemonSummaryModelAdapter().typeId,
        PokemonDetailModelAdapter().typeId,
        PokemonAbilityAdapter().typeId,
        PokemonStatAdapter().typeId,
      ],
      [0, 1, 2, 3, 4],
    );
  });

  test('reads a summary as it was saved', () {
    final read = _roundTrip(_summary) as PokemonSummaryModel;

    expect(read.id, 25);
    expect(read.name, 'pikachu');
  });

  for (final (name, page) in <(String, PokemonPageModel)>[
    (
      'a page with more pages after it',
      const PokemonPageModel(
        next: 'next-url',
        results: [
          _summary,
          PokemonSummaryModel(id: 26, name: 'raichu'),
        ],
      ),
    ),
    ('the last page', const PokemonPageModel(next: null, results: [_summary])),
    ('an empty page', const PokemonPageModel(next: null, results: [])),
  ]) {
    test('reads $name as it was saved', () {
      final read = _roundTrip(page) as PokemonPageModel;

      expect(read.next, page.next);
      expect(read.toEntity(), page.toEntity());
    });
  }

  group('data with another shape fails while it is read', () {
    for (final (name, adapter, fields)
        in <(String, TypeAdapter<Object?>, List<Object?>)>[
          (
            'a summary with a text id',
            PokemonSummaryModelAdapter(),
            ['25', 'a'],
          ),
          (
            'a page with a wrong item',
            PokemonPageModelAdapter(),
            [
              null,
              ['pikachu'],
            ],
          ),
        ]) {
      test(name, () {
        expect(
          () => adapter.read(_readerOf(fields)),
          throwsA(isA<TypeError>()),
        );
      });
    }
  });
}
