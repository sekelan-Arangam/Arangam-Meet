import 'dart:math';

/// Generates and validates short, easy-to-say Arangam meeting codes (abc-defg-hij).
/// Avoids visually/phonetically ambiguous characters (l, o, i, 0, 1).
class MeetingCode {
  static const String _alphabet = 'abcdefghjkmnpqrstuvwxyz23456789';
  static final RegExp _codeRegex = RegExp(r'^[a-z0-9]{3}-[a-z0-9]{4}-[a-z0-9]{3}$');
  static final RegExp _extractRegex = RegExp(r'([a-z0-9]{3}-[a-z0-9]{4}-[a-z0-9]{3})');

  static String generate() {
    final rng = Random.secure();
    String chunk(int length) => List.generate(
          length,
          (_) => _alphabet[rng.nextInt(_alphabet.length)],
        ).join();
    return '${chunk(3)}-${chunk(4)}-${chunk(3)}';
  }

  static bool isValid(String code) => _codeRegex.hasMatch(code.trim().toLowerCase());

  /// Accepts either a raw code ("abc-defg-hij") or a full link ("https://.../room/abc-defg-hij").
  static String? extract(String input) {
    final normalized = input.trim().toLowerCase();
    if (_codeRegex.hasMatch(normalized)) {
      return normalized;
    }
    final match = _extractRegex.firstMatch(normalized);
    return match?.group(1);
  }
}
