// Hive has no public way to serialize in memory, without a box on disk.
// ignore_for_file: implementation_imports

import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive_ce.dart';
import 'package:hive_ce/src/binary/binary_reader_impl.dart';
import 'package:hive_ce/src/binary/binary_writer_impl.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_ability_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_detail_model_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_page_model_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_stat_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/pokemon_summary_model_adapter.dart';
import 'package:pokedex/features/pokemon/data/adapters/register_pokemon_adapters.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_detail_model.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_page_model.dart';
import 'package:pokedex/features/pokemon/data/models/pokemon_summary_model.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_ability.dart';
import 'package:pokedex/features/pokemon/domain/entities/pokemon_stat.dart';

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

// Every field has a different value, so swapping two of them is noticed.
const _detail = PokemonDetailModel(
  id: 25,
  name: 'pikachu',
  spriteUrl: 'sprite-url',
  height: 4,
  weight: 60,
  types: ['electric', 'flying'],
  abilities: [
    PokemonAbility(name: 'static', isHidden: false),
    PokemonAbility(name: 'lightning-rod', isHidden: true),
  ],
  stats: [
    PokemonStat(name: 'hp', baseValue: 35),
    PokemonStat(name: 'speed', baseValue: 90),
  ],
);

const _bareDetail = PokemonDetailModel(
  id: 10301,
  name: 'zygarde-mega',
  spriteUrl: null,
  height: 77,
  weight: 6100,
  types: [],
  abilities: [],
  stats: [],
);

void _expectSameDetail(Object? read, PokemonDetailModel expected) {
  expect(read, isA<PokemonDetailModel>());
  expect((read! as PokemonDetailModel).toEntity(), expected.toEntity());
}

void main() {
  // It throws if two adapters share a typeId.
  setUpAll(registerPokemonAdapters);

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

  test('reads an ability as it was saved', () {
    const ability = PokemonAbility(name: 'lightning-rod', isHidden: true);

    expect(_roundTrip(ability), ability);
  });

  test('reads a stat as it was saved', () {
    const stat = PokemonStat(name: 'speed', baseValue: 90);

    expect(_roundTrip(stat), stat);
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

  test('reads a complete detail as it was saved', () {
    _expectSameDetail(_roundTrip(_detail), _detail);
  });

  test('reads a detail without sprite or lists as it was saved', () {
    _expectSameDetail(_roundTrip(_bareDetail), _bareDetail);
  });

  test('reads a cache entry, keeping the date in UTC', () {
    final cachedAt = DateTime.utc(2026, 11, 27, 18, 30, 15, 123);

    final read =
        _roundTrip({'cachedAt': cachedAt, 'data': _detail})
            as Map<dynamic, dynamic>;

    expect(read['cachedAt'], cachedAt);
    expect((read['cachedAt'] as DateTime).isUtc, isTrue);
    _expectSameDetail(read['data'], _detail);
  });

  group('data with another shape fails while it is read', () {
    for (final (name, adapter, fields)
        in <(String, TypeAdapter<Object?>, List<Object?>)>[
          (
            'a summary with a text id',
            PokemonSummaryModelAdapter(),
            ['25', 'a'],
          ),
          ('an ability without a bool', PokemonAbilityAdapter(), ['a', 'yes']),
          ('a stat with a text value', PokemonStatAdapter(), ['hp', '35']),
          (
            'a page with a wrong item',
            PokemonPageModelAdapter(),
            [
              null,
              ['pikachu'],
            ],
          ),
          // A lazy cast would only fail later, outside the cache.
          (
            'a detail with a wrong type in a list',
            PokemonDetailModelAdapter(),
            [
              25,
              'a',
              null,
              4,
              60,
              [1],
              <Object>[],
              <Object>[],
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
