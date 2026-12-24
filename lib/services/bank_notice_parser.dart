import '../models/bank_notice.dart';
import '../models/bank_payment.dart';
import '../models/money_currency.dart';

/// Reads the amount and the place out of a bank notification's words.
///
/// The first amount with a currency is the payment: banks put what was paid
/// before the balance that is left. Numbers are read the Serbian way
/// (1.250,00), and the English way (1,250.00) when they are written so.
///
/// The place is either named ("na prodajnom mestu LIDL") or listed after the
/// amount and the date, the way Yettel Bank writes it.
class BankNoticeParser {
  const BankNoticeParser();

  static const String _number =
      r'\d{1,3}(?:,\d{3})+(?:\.\d{1,2})?' // 1,250.00
      r'|\d{1,3}(?:[. ]\d{3})+(?:,\d{1,2})?' // 1.250,00
      r'|\d+(?:[.,]\d{1,2})?'; // 1250 or 1250,00
  static const String _currency = r'rsd|din\b\.?|eur|€';

  static final RegExp _amountFirst = RegExp(
      '(?<![\\d.,])($_number)\\s?($_currency)',
      caseSensitive: false);
  static final RegExp _currencyFirst = RegExp(
      '(?<![a-z])(rsd|eur|€)\\s?($_number)(?![\\d])',
      caseSensitive: false);

  /// The words banks put before the place, and the ones that end it.
  static final RegExp _place = RegExp(
      r'(?:na prodajnom mestu|prodajno mesto|prodajnom mestu|mesto transakcije'
      r'|mesto|trgovac|kod trgovca|merchant)\s*:?\s*(.+?)\s*'
      r'(?=$|[.;\n]|,?\s+(?:dana|datum|vreme|iznos|u iznosu|raspolo|stanje|kartic)\b)',
      caseSensitive: false);

  /// The place where it is listed and not named: "iznos: 1,275.50 RSD,
  /// 24.12.2026, MAXI 321        BEOGRAD . Trenutno raspolozivo: ...".
  static final RegExp _placeAfterDate = RegExp(
      '(?:$_currency),\\s*\\d{1,2}\\.\\d{1,2}\\.\\d{4}\\.?,\\s*(.+?)\\s*'
      r'(?=$|\n|\s\.(?:\s|$)|\.?\s+(?:trenutno|raspolo|stanje)\b)',
      caseSensitive: false);

  /// Null when the words hold no amount: the notice is not a payment this
  /// reader can make out.
  BankPayment? parse(BankNotice notice) {
    final words = '${notice.title}\n${notice.text}';
    final a = _amountFirst.firstMatch(words);
    final b = _currencyFirst.firstMatch(words);
    final String number;
    final String currency;
    if (a != null && (b == null || a.start <= b.start)) {
      number = a.group(1)!;
      currency = a.group(2)!;
    } else if (b != null) {
      number = b.group(2)!;
      currency = b.group(1)!;
    } else {
      return null;
    }
    final amount = _amount(number);
    if (amount == null || amount <= 0) return null;
    return BankPayment(
      amount: amount,
      currency: currency.toLowerCase().startsWith(RegExp('eur|€'))
          ? MoneyCurrency.eur
          : MoneyCurrency.rsd,
      merchant: _placeIn(notice.text),
    );
  }

  /// The place a payment was made at; empty when the words give none.
  static String _placeIn(String words) {
    // A listed place is padded with spaces up to the town after it; the
    // town is left out, so the same shop is one place wherever it stands.
    final listed = _placeAfterDate.firstMatch(words)?.group(1);
    if (listed != null) return listed.split(RegExp(r'\s{2,}')).first.trim();
    return _place.firstMatch(words)?.group(1)?.trim() ?? '';
  }

  static double? _amount(String written) {
    var s = written.replaceAll(' ', '');
    if (RegExp(r'^\d{1,3}(,\d{3})+(\.\d{1,2})?$').hasMatch(s)) {
      s = s.replaceAll(',', '');
    } else if (s.contains(',')) {
      s = s.replaceAll('.', '').replaceAll(',', '.');
    } else if (RegExp(r'^\d{1,3}(\.\d{3})+$').hasMatch(s)) {
      s = s.replaceAll('.', '');
    }
    return double.tryParse(s);
  }
}
