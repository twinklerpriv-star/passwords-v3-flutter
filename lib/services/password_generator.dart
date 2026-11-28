import 'dart:math';

class PasswordGenerator {
  static const String _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const String _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _digits = '0123456789';
  static const String _symbols = '!@#\$%^&*()-_=+[]{}|;:,.<>?';

  final Random _random;

  PasswordGenerator({Random? random}) : _random = random ?? Random.secure();

  String generate({
    int length = 16,
    bool includeUpper = true,
    bool includeDigits = true,
    bool includeSymbols = true,
  }) {
    final targetLength = length.clamp(8, 64);

    final pools = <String>[_lower];
    if (includeUpper) pools.add(_upper);
    if (includeDigits) pools.add(_digits);
    if (includeSymbols) pools.add(_symbols);

    final allChars = pools.join();
    final chars = <String>[];

    for (final pool in pools) {
      chars.add(pool[_random.nextInt(pool.length)]);
    }

    while (chars.length < targetLength) {
      chars.add(allChars[_random.nextInt(allChars.length)]);
    }

    chars.shuffle(_random);
    return chars.join();
  }
}
