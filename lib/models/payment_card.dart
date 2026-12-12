/// A card saved by a shopper for faster checkout.
///
/// Only the masked digits, holder and expiry are kept — the full number and
/// the CVV are never stored.
class PaymentCard {
  const PaymentCard({
    required this.id,
    required this.holder,
    required this.last4,
    required this.expiry,
    this.brand = 'Card',
    this.accountKey = '',
  });

  final String id;
  final String holder;

  /// Last four digits, shown as `•••• •••• •••• 4242`.
  final String last4;

  /// Expiration in `MM/YY` form.
  final String expiry;

  /// Visa / Mastercard / Amex / Card.
  final String brand;

  /// Masked account address of the owner, so cards are per account.
  final String accountKey;

  String get maskedNumber => '•••• •••• •••• $last4';

  String get label => '$brand $maskedNumber';

  /// Short form for an order row, e.g. `Visa •••• 4242`.
  String get shortLabel => '$brand •••• $last4';

  Map<String, dynamic> toJson() => <String, dynamic>{
    'id': id,
    'holder': holder,
    'last4': last4,
    'expiry': expiry,
    'brand': brand,
    'accountKey': accountKey,
  };

  factory PaymentCard.fromJson(Map<String, dynamic> json) => PaymentCard(
    id: '${json['id'] ?? ''}',
    holder: '${json['holder'] ?? ''}',
    last4: '${json['last4'] ?? ''}',
    expiry: '${json['expiry'] ?? ''}',
    brand: '${json['brand'] ?? 'Card'}',
    accountKey: '${json['accountKey'] ?? ''}',
  );

  /// Digits of a card number, ignoring spaces and dashes.
  static String digitsOnly(String input) => input.replaceAll(RegExp(r'\D'), '');

  /// Card number check: 13–19 digits and a valid Luhn checksum.
  static bool isValidNumber(String input) {
    final String digits = digitsOnly(input);
    if (digits.length < 13 || digits.length > 19) {
      return false;
    }
    int sum = 0;
    bool doubleDigit = false;
    for (int i = digits.length - 1; i >= 0; i--) {
      int digit = digits.codeUnitAt(i) - 0x30;
      if (doubleDigit) {
        digit *= 2;
        if (digit > 9) {
          digit -= 9;
        }
      }
      sum += digit;
      doubleDigit = !doubleDigit;
    }
    return sum % 10 == 0;
  }

  /// `MM/YY`, a real month and not in the past.
  static bool isValidExpiry(String input, {DateTime? now}) {
    final RegExpMatch? match = RegExp(r'^(\d{2})\s*/\s*(\d{2})$')
        .firstMatch(input.trim());
    if (match == null) {
      return false;
    }
    final int month = int.parse(match.group(1)!);
    final int year = 2000 + int.parse(match.group(2)!);
    if (month < 1 || month > 12) {
      return false;
    }
    final DateTime today = now ?? DateTime.now();
    return year > today.year || (year == today.year && month >= today.month);
  }

  static bool isValidCvv(String input) =>
      RegExp(r'^\d{3,4}$').hasMatch(input.trim());

  static String brandFor(String input) {
    final String digits = digitsOnly(input);
    if (digits.startsWith('4')) {
      return 'Visa';
    }
    if (digits.startsWith('34') || digits.startsWith('37')) {
      return 'Amex';
    }
    if (digits.length >= 2) {
      final int prefix = int.parse(digits.substring(0, 2));
      if (prefix >= 51 && prefix <= 55) {
        return 'Mastercard';
      }
    }
    if (digits.length >= 4) {
      final int prefix = int.parse(digits.substring(0, 4));
      if (prefix >= 2221 && prefix <= 2720) {
        return 'Mastercard';
      }
    }
    return 'Card';
  }
}
