import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/features/pokemon_detail/presentation/formatters/pokemon_detail_formatters.dart';

void main() {
  group('formatHeight', () {
    test('turns decimeters into meters with one decimal', () {
      expect(formatHeight(4), '0.4 m');
      expect(formatHeight(17), '1.7 m');
      expect(formatHeight(20), '2.0 m');
    });
  });

  group('formatWeight', () {
    test('turns hectograms into kilograms with one decimal', () {
      expect(formatWeight(60), '6.0 kg');
      expect(formatWeight(608), '60.8 kg');
      expect(formatWeight(6100), '610.0 kg');
    });
  });

  group('formatStatLabel', () {
    const labels = {
      'hp': 'HP',
      'attack': 'Attack',
      'defense': 'Defense',
      'special-attack': 'Sp. Attack',
      'special-defense': 'Sp. Defense',
      'speed': 'Speed',
    };

    for (final MapEntry(key: name, value: label) in labels.entries) {
      test('labels $name as $label', () {
        expect(formatStatLabel(name), label);
      });
    }

    test('formats an unknown stat like a name', () {
      expect(formatStatLabel('critical-hit'), 'Critical Hit');
    });
  });
}
