import 'package:flutter_test/flutter_test.dart';
import 'package:pokedex/core/layout/breakpoints.dart';

void main() {
  group('isWideLayout', () {
    test('is narrow below the breakpoint', () {
      expect(isWideLayout(360), isFalse);
      expect(isWideLayout(599), isFalse);
      expect(isWideLayout(599.9), isFalse);
    });

    test('is wide from the breakpoint on', () {
      expect(isWideLayout(600), isTrue);
      expect(isWideLayout(1440), isTrue);
    });

    test('breaks at 600', () {
      expect(wideLayoutBreakpoint, 600);
    });
  });
}
