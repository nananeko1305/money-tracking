import 'package:budget_tracker/models/bank_notice.dart';
import 'package:budget_tracker/models/money_currency.dart';
import 'package:budget_tracker/services/bank_notice_parser.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const parser = BankNoticeParser();

  BankNotice notice(String text, {String title = 'Yettel Bank'}) => BankNotice(
        id: 'n',
        title: title,
        text: text,
        postedAt: DateTime(2026, 12, 14, 12),
      );

  test('the payment is the first amount, not the balance after it', () {
    final p = parser.parse(notice(
        'Placanje karticom u iznosu od 1.250,00 RSD na prodajnom mestu '
        'LIDL SRBIJA KD 0123 dana 14.12.2026. Raspolozivo stanje: 45.678,90 RSD'))!;
    expect(p.amount, 1250);
    expect(p.currency, MoneyCurrency.rsd);
    expect(p.merchant, 'LIDL SRBIJA KD 0123');
    expect(p.merchantKey, 'LIDL SRBIJA KD');
  });

  test('labelled lines are read too', () {
    final p = parser.parse(notice(
        'Kartica: 5351****1234\nIznos: 899,99 RSD\nMesto: NIS PETROL BS ZEMUN 2\n'
        'Datum: 14.12.2026 11:02\nRaspolozivo: 12.000,00 RSD'))!;
    expect(p.amount, 899.99);
    expect(p.merchant, 'NIS PETROL BS ZEMUN 2');
  });

  test('a place listed after the date is read, without its town', () {
    final maxi = parser.parse(notice(
        'Karticom  1234****5678, iznos: 1,275.50 RSD, 24.12.2026, '
        '105 - MAXI 321        BEOGRAD . Trenutno raspolozivo: 12.345,60 RSD'
        '     .',
        title: 'Transakcija je izvršena'))!;
    expect(maxi.amount, 1275.5);
    expect(maxi.currency, MoneyCurrency.rsd);
    expect(maxi.merchant, '105 - MAXI 321');
    expect(maxi.merchantKey, 'MAXI');

    // A comma in the place's name does not end it.
    final post = parser.parse(notice(
        'Karticom  1234****5678, iznos: 2,450.00 RSD, 24.12.2026, '
        'Zemun 4, Galenika     Beograd . Trenutno raspolozivo: 9.876,54 RSD'
        '     .'))!;
    expect(post.amount, 2450);
    expect(post.merchant, 'Zemun 4, Galenika');
    expect(post.merchantKey, 'ZEMUN GALENIKA');
  });

  test('amounts are read however they are written', () {
    double? amount(String text) => parser.parse(notice(text))?.amount;
    expect(amount('Iznos 500 din'), 500);
    expect(amount('Iznos 1.250 RSD'), 1250);
    expect(amount('Iznos 12,50 EUR'), 12.5);
    expect(amount('Iznos 12.50 EUR'), 12.5);
    expect(amount('Iznos 1,250.00 RSD'), 1250);
    expect(amount('Iznos 1 250,00 RSD'), 1250);
    expect(amount('Iznos: RSD 2.300,00'), 2300);
    expect(amount('Iznos 1250,00RSD'), 1250);
  });

  test('euros are told from dinars', () {
    expect(parser.parse(notice('Placeno 19,99 EUR'))!.currency,
        MoneyCurrency.eur);
    expect(parser.parse(notice('Placeno 19,99 €'))!.currency,
        MoneyCurrency.eur);
    expect(parser.parse(notice('Placeno 1.999 din.'))!.currency,
        MoneyCurrency.rsd);
  });

  test('a date or a card number is not an amount', () {
    expect(parser.parse(notice('Kartica 5351 je aktivirana 14.12.2026.')),
        isNull);
    expect(parser.parse(notice('Nova ponuda samo za vas!')), isNull);
  });

  test('with no place named the payment still has its amount', () {
    final p = parser.parse(notice('Skinuto je 3.400,00 RSD sa racuna.'))!;
    expect(p.amount, 3400);
    expect(p.merchant, '');
    expect(p.merchantKey, '');
  });
}
