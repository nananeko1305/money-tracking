import 'money_currency.dart';

/// What a bank notification says was paid: how much, in which currency and,
/// when the text names it, where.
class BankPayment {
  const BankPayment({
    required this.amount,
    required this.currency,
    this.merchant = '',
  });

  final double amount;
  final MoneyCurrency currency;

  /// The place as the bank wrote it; empty when the text does not name one.
  final String merchant;

  /// The place without its changing parts (shop numbers, punctuation,
  /// letter case), so the same shop is known the next time; empty when
  /// there is nothing to go by.
  String get merchantKey => merchant
      .toUpperCase()
      .replaceAll(RegExp(r'[^A-ZČĆŠĐŽ ]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
}
