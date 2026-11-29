import '../../../core/money/money.dart';

/// Rewrites advice that still says "centimes" or "cents" into the user's currency.
String rewriteAdviceMoney(String text, String currency, [String? locale]) {
  final million = Money(cents: 1000000, currency: currency).formatWhole(locale);
  var out = text.replaceAll(
    RegExp(r'\bun million de centimes\b', caseSensitive: false),
    million,
  );
  final pattern = RegExp(
    r'(\d{1,3}(?:[ \u00a0\u202f]\d{3})+|\d+)\s*(?:de\s+)?(?:centimes?|cents)\b',
    caseSensitive: false,
  );
  return out.replaceAllMapped(pattern, (match) {
    final digits = match.group(1)!.replaceAll(RegExp(r'\D'), '');
    final cents = int.tryParse(digits);
    if (cents == null) return match.group(0)!;
    return Money(cents: cents, currency: currency).formatWhole(locale);
  });
}
