import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_detail/data/models/pokemon_detail_model.dart';
import 'package:pokedex/features/pokemon_detail/domain/entities/pokemon_ability.dart';
import 'package:pokedex/features/pokemon_detail/domain/entities/pokemon_detail.dart';
import 'package:pokedex/features/pokemon_detail/domain/entities/pokemon_stat.dart';

const _spriteUrl = 'https://example.com/sprites/25.png';

/// A trimmed `/pokemon/{id}/` response, with types and abilities out of order.
Map<String, dynamic> _json() {
  return {
    'id': 25,
    'name': 'pikachu',
    'height': 4,
    'weight': 60,
    'sprites': <String, dynamic>{'front_default': _spriteUrl},
    'types': [
      {
        'slot': 2,
        'type': {'name': 'flying'},
      },
      {
        'slot': 1,
        'type': {'name': 'electric'},
      },
    ],
    'abilities': [
      {
        'slot': 3,
        'is_hidden': true,
        'ability': {'name': 'lightning-rod'},
      },
      {
        'slot': 1,
        'is_hidden': false,
        'ability': {'name': 'static'},
      },
    ],
    'stats': [
      {
        'base_stat': 35,
        'stat': {'name': 'hp'},
      },
      {
        'base_stat': 90,
        'stat': {'name': 'speed'},
      },
    ],
  };
}

PokemonDetail _parse(Map<String, dynamic> json) {
  return PokemonDetailModel.fromJson(json).toEntity();
}

void main() {
  group('PokemonDetailModel', () {
    test('reads every field, with types and abilities ordered by slot', () {
      expect(
        _parse(_json()),
        const PokemonDetail(
          id: 25,
          name: 'pikachu',
          spriteUrl: _spriteUrl,
          heightInDecimeters: 4,
          weightInHectograms: 60,
          types: ['electric', 'flying'],
          abilities: [
            PokemonAbility(name: 'static', isHidden: false),
            PokemonAbility(name: 'lightning-rod', isHidden: true),
          ],
          stats: [
            PokemonStat(name: 'hp', baseValue: 35),
            PokemonStat(name: 'speed', baseValue: 90),
          ],
        ),
      );
    });

    test('has no sprite when front_default is null', () {
      final json = _json()..['sprites'] = {'front_default': null};

      expect(_parse(json).spriteUrl, isNull);
    });

    test('accepts an empty list of abilities', () {
      final json = _json()..['abilities'] = <dynamic>[];

      expect(_parse(json).abilities, isEmpty);
    });

    for (final field in [
      'id',
      'name',
      'height',
      'weight',
      'sprites',
      'types',
      'abilities',
      'stats',
    ]) {
      test('throws TypeError when $field is missing', () {
        final json = _json()..remove(field);

        expect(
          () => PokemonDetailModel.fromJson(json),
          throwsA(isA<TypeError>()),
        );
      });
    }

    test('throws TypeError when a nested field has another type', () {
      final json = _json()
        ..['stats'] = [
          {
            'base_stat': '35',
            'stat': {'name': 'hp'},
          },
        ];

      expect(
        () => PokemonDetailModel.fromJson(json),
        throwsA(isA<TypeError>()),
      );
    });
  });
}
