import 'package:fieldpulse/core/version/version.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('compares numerically, not as text', () {
    expect(isBelowMinimum('1.9.0', '1.10.0'), isTrue);
    expect(isBelowMinimum('1.10.0', '1.9.0'), isFalse);
  });

  test('equal versions are not below minimum', () {
    expect(isBelowMinimum('1.0.0', '1.0.0'), isFalse);
    expect(isBelowMinimum('1.0', '1.0.0'), isFalse);
  });

  test('ignores build number and suffix', () {
    expect(isBelowMinimum('1.2.0+345', '1.2.0'), isFalse);
    expect(isBelowMinimum('1.2.0-rc1', '1.2.1'), isTrue);
  });

  test('fallback config never forces an update', () {
    expect(isBelowMinimum('0.0.1', '0.0.0'), isFalse);
  });
}
