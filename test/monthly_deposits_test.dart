import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:budget_tracker/models/money_currency.dart';
import 'package:budget_tracker/models/savings_fund.dart';
import 'package:budget_tracker/services/savings_repository.dart';
import 'package:budget_tracker/services/user_collections.dart';
import 'package:budget_tracker/services/user_session.dart';

import 'fake_account.dart';

void main() {
  late DateTime now;
  late FakeFirebaseFirestore db;
  setUp(() {
    now = DateTime(2026, 12, 14);
    db = FakeFirebaseFirestore();
  });

  /// One "phone" on the shared account.
  Future<UserSession> phone() => openFakeSession(firestore: db, clock: () => now);

  /// Opens the app on [session] at [date]: what a data change or a resume
  /// sets off.
  Future<void> openOn(UserSession session, DateTime date) async {
    now = date;
    session.checkMonth();
    session.checkMonth(); // a second check must not pay again
    await settle();
  }

  Future<SavingsFund> onlyFund(UserSession session) async =>
      (await SavingsRepository(session).funds()).single;

  test('switching it on pays nothing for the month it is switched on in',
      () async {
    final session = await phone();
    await SavingsRepository(session).addFund('Dinari', monthlyDeposit: 25000);
    await settle();
    await openOn(session, DateTime(2026, 12, 31, 23));

    final fund = await onlyFund(session);
    expect(fund.monthlyDeposit, 25000);
    expect(fund.depositedThrough, '2026-12');
    expect(fund.entries, isEmpty);
  });

  test('the first of the next month brings one deposit', () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final made = await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();

    await openOn(session, DateTime(2027, 1, 1, 8));

    final fund = await onlyFund(session);
    final entry = fund.entries.single;
    expect(entry.id, made.autoDepositId('2027-01'));
    expect(SavingsFund.isAutoDeposit(entry), isTrue);
    expect(entry.amount, 25000);
    expect(entry.description, isEmpty);
    expect(entry.date, DateTime(2027, 1).toIso8601String());
    expect(fund.currencyOf(entry), MoneyCurrency.rsd);
    expect(fund.depositedThrough, '2027-01');
    // It comes out of January's income from the first day.
    expect(await savings.netSavedInMonth(now), {MoneyCurrency.rsd: 25000});
  });

  test('a deposit made by hand is not taken for an automatic one', () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final fund = await savings.addFund('Dinari');
    await savings.deposit(fund.id, 11000, '');
    await settle();

    final entry = (await onlyFund(session)).entries.single;
    expect(SavingsFund.isAutoDeposit(entry), isFalse);
  });

  test('two phones paying the same month leave one deposit', () async {
    final phoneA = await phone();
    await SavingsRepository(phoneA).addFund('Dinari', monthlyDeposit: 25000);
    await settle();
    final phoneB = await phone();

    now = DateTime(2027, 1, 2);
    phoneA.checkMonth();
    phoneB.checkMonth();
    await settle();

    final entries = await db
        .collection('users')
        .doc(testUid)
        .collection(UserCollections.savingsEntriesName)
        .get();
    expect(entries.docs, hasLength(1));
    expect((await onlyFund(phoneB)).balanceIn(MoneyCurrency.rsd), 25000);
  });

  test('months the app was not opened in are caught up, each on its own',
      () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();

    await openOn(session, DateTime(2027, 3, 10));

    final fund = await onlyFund(session);
    expect(fund.entries.map((e) => e.date), [
      DateTime(2027, 1).toIso8601String(),
      DateTime(2027, 2).toIso8601String(),
      DateTime(2027, 3).toIso8601String(),
    ]);
    expect(fund.depositedThrough, '2027-03');
    // Only March's deposit comes out of March's income.
    expect(await savings.netSavedInMonth(now), {MoneyCurrency.rsd: 25000});
  });

  test('a long absence is caught up for the last 12 months only', () async {
    final session = await phone();
    await SavingsRepository(session).addFund('Dinari', monthlyDeposit: 1000);
    await settle();

    await openOn(session, DateTime(2029, 6, 1));

    final fund = await onlyFund(session);
    expect(fund.entries, hasLength(12));
    expect(fund.entries.first.date, DateTime(2028, 7).toIso8601String());
    expect(fund.entries.last.date, DateTime(2029, 6).toIso8601String());
  });

  test('an automatic deposit the user deleted stays deleted', () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final made = await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();
    await openOn(session, DateTime(2027, 1, 1));

    await savings.deleteEntry(made.id, made.autoDepositId('2027-01'));
    await settle();
    await openOn(session, DateTime(2027, 1, 20));
    // Another phone, which never paid January itself, leaves it alone too.
    final other = await phone();
    await openOn(other, DateTime(2027, 1, 21));

    expect((await onlyFund(other)).entries, isEmpty);
  });

  test('switched off it stops, and switching it on again skips the gap',
      () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final made = await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();

    await savings.updateFund(made.id, monthlyDeposit: 0);
    await settle();
    await openOn(session, DateTime(2027, 2, 5));
    expect((await onlyFund(session)).entries, isEmpty);

    await savings.updateFund(made.id, monthlyDeposit: 10000);
    await settle();
    await openOn(session, DateTime(2027, 2, 6));
    expect((await onlyFund(session)).entries, isEmpty);

    await openOn(session, DateTime(2027, 3, 1));
    final fund = await onlyFund(session);
    expect(fund.entries.single.amount, 10000);
    expect(fund.entries.single.date, DateTime(2027, 3).toIso8601String());
  });

  test('changing the amount keeps the schedule', () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final made = await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();
    await openOn(session, DateTime(2027, 1, 1));

    await savings.updateFund(made.id, name: 'Dinari', monthlyDeposit: 30000);
    await settle();
    await openOn(session, DateTime(2027, 2, 1));

    final fund = await onlyFund(session);
    expect(fund.entries.map((e) => e.amount), [25000, 30000]);
    expect(fund.depositedThrough, '2027-02');
  });

  test('editing a fund without touching the deposit leaves it as it was',
      () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    final made = await savings.addFund('Dinari', monthlyDeposit: 25000);
    await settle();

    await savings.updateFund(made.id, name: 'Dinarska štednja', target: 500000);
    await settle();

    final fund = await onlyFund(session);
    expect(fund.name, 'Dinarska štednja');
    expect(fund.monthlyDeposit, 25000);
    expect(fund.depositedThrough, '2026-12');
  });

  test('a fund in euros is paid in euros', () async {
    final session = await phone();
    final savings = SavingsRepository(session);
    await savings.addFund('Evri',
        currency: MoneyCurrency.eur, monthlyDeposit: 100);
    await settle();

    await openOn(session, DateTime(2027, 1, 3));

    final fund = await onlyFund(session);
    expect(fund.balanceIn(MoneyCurrency.eur), 100);
    expect(await savings.netSavedInMonth(now), {MoneyCurrency.eur: 100});
  });

  test('a fund without an automatic deposit is never paid', () async {
    final session = await phone();
    await SavingsRepository(session).addFund('Odmor');
    await settle();

    await openOn(session, DateTime(2027, 5, 1));

    final fund = await onlyFund(session);
    expect(fund.entries, isEmpty);
    expect(fund.depositedThrough, isNull);
  });
}
