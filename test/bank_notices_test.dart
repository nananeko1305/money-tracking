import 'dart:convert';

import 'package:budget_tracker/app.dart';
import 'package:budget_tracker/services/bank_notices.dart';
import 'package:budget_tracker/widgets/bank_notices_card.dart';
import 'package:budget_tracker/widgets/category_card.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Stands in for the phone: the notices it has kept and the ones handed
/// back as done.
class FakePhone {
  FakePhone(WidgetTester tester) {
    tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(BankNotices.channel, _answer);
    addTearDown(() => tester.binding.defaultBinaryMessenger
        .setMockMethodCallHandler(BankNotices.channel, null));
  }

  final List<Map<String, Object>> notices = [];
  final List<String> done = [];
  int _next = 0;

  void notify(
    String text, {
    String title = 'Yettel Bank',
    String bank = 'Yettel Bank',
  }) =>
      notices.add({
        'id': 'n${_next++}',
        'title': title,
        'bank': bank,
        'text': text,
        'postedAt': DateTime(2026, 12, 14, 9, 30).millisecondsSinceEpoch,
      });

  Future<Object?> _answer(MethodCall call) async {
    switch (call.method) {
      case 'isEnabled':
        return true;
      case 'pending':
        return jsonEncode(notices);
      case 'markDone':
        final ids = (call.arguments as List).cast<String>();
        done.addAll(ids);
        notices.removeWhere((n) => ids.contains(n['id']));
        return null;
    }
    return null;
  }
}

void main() {
  const lidl = 'Placanje karticom u iznosu od 1.250,00 RSD na prodajnom '
      'mestu LIDL SRBIJA KD 0123 dana 14.12.2026. Raspolozivo: 45.678,90 RSD';

  Future<void> pumpApp(WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({'onboarding_seen': true});
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(AppRoot(
      auth: MockFirebaseAuth(
        signedIn: true,
        mockUser: MockUser(uid: 'ana', email: 'ana@example.com'),
      ),
      firestore: FakeFirebaseFirestore(),
    ));
    await tester.pumpAndSettle();
  }

  Future<void> tapText(WidgetTester tester, String text) async {
    await tester.tap(find.text(text).last);
    await tester.pumpAndSettle();
  }

  Future<void> addCategory(WidgetTester tester, String name) async {
    await tester.dragUntilVisible(find.text('Dodaj kategoriju'),
        find.byType(ListView).hitTestable().first, const Offset(0, -300));
    await tester.pumpAndSettle();
    await tapText(tester, 'Dodaj kategoriju');
    await tester.enterText(find.widgetWithText(TextField, 'Naziv'), name);
    await tester.enterText(find.widgetWithText(TextField, 'Budžet'), '20000');
    await tapText(tester, 'Sačuvaj');
  }

  /// The app comes back to the front, as after a payment was made.
  Future<void> reopen(WidgetTester tester) async {
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();
  }

  Future<void> toTop(WidgetTester tester) async {
    await tester.drag(
        find.byType(ListView).hitTestable().first, const Offset(0, 3000));
    await tester.pumpAndSettle();
  }

  testWidgets('with nothing from the bank there is no card', (tester) async {
    FakePhone(tester);
    await pumpApp(tester);
    expect(find.byType(BankNoticesCard), findsNothing);
  });

  testWidgets('a payment waits for its category, and the place is remembered',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    await addCategory(tester, 'Hrana');
    await addCategory(tester, 'Gorivo');

    phone.notify(lidl);
    await reopen(tester);
    await toTop(tester);
    expect(find.byType(BankNoticesCard), findsOneWidget);
    expect(find.text('LIDL SRBIJA KD 0123'), findsOneWidget);
    expect(find.text('1.250 din'), findsOneWidget);
    expect(find.text('Izaberi kategoriju'), findsOneWidget);

    // Nothing is added before a category is chosen.
    final add = find.byTooltip('Dodaj trošak');
    expect(tester.widget<IconButton>(find.ancestor(
            of: find.byIcon(Icons.check_circle),
            matching: find.byType(IconButton)))
        .onPressed, isNull);
    expect(phone.done, isEmpty);

    await tapText(tester, 'Izaberi kategoriju');
    await tapText(tester, 'Hrana');
    await tester.tap(add);
    await tester.pumpAndSettle();

    // The expense is in the category, under the place's name, and the
    // notice is gone.
    expect(phone.done, ['n0']);
    expect(find.byType(BankNoticesCard), findsNothing);
    expect(find.text('1.250 din (6%)', skipOffstage: false), findsOneWidget);

    // The next payment at the same shop, another branch, knows its category.
    phone.notify(lidl.replaceAll('0123', '0456').replaceAll('1.250', '800'));
    await reopen(tester);
    await toTop(tester);
    expect(find.text('LIDL SRBIJA KD 0456'), findsOneWidget);
    expect(find.text('Izaberi kategoriju'), findsNothing);
    expect(
        find.descendant(
            of: find.byType(BankNoticesCard), matching: find.text('Hrana')),
        findsOneWidget);
    await tester.tap(add);
    await tester.pumpAndSettle();
    expect(phone.done, ['n0', 'n1']);
    expect(find.text('2.050 din (10%)', skipOffstage: false), findsOneWidget);
  });

  testWidgets('a notice can be let go, and a place left out for good',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    await addCategory(tester, 'Hrana');

    // Let go once: nothing is added and nothing is remembered.
    phone.notify(lidl);
    await reopen(tester);
    await toTop(tester);
    await tester.tap(find.byTooltip('Preskoči'));
    await tester.pumpAndSettle();
    expect(phone.done, ['n0']);
    expect(find.byType(BankNoticesCard), findsNothing);
    expect(find.text('0 din (0%)', skipOffstage: false), findsOneWidget);

    // A place that is never an expense is remembered as such.
    const rent = 'Placanje u iznosu od 47.200,00 RSD na prodajnom mestu '
        'STAN KIRIJA dana 14.12.2026.';
    phone.notify(rent);
    await reopen(tester);
    await toTop(tester);
    await tapText(tester, 'Izaberi kategoriju');
    await tapText(tester, 'Ne računaj ovo mesto');
    await tester.tap(find.byTooltip('Dodaj trošak'));
    await tester.pumpAndSettle();
    expect(phone.done, ['n0', 'n1']);
    expect(find.text('0 din (0%)', skipOffstage: false), findsOneWidget);

    phone.notify(rent);
    await reopen(tester);
    await toTop(tester);
    expect(
        find.descendant(
            of: find.byType(BankNoticesCard),
            matching: find.text('Ne računaj ovo mesto')),
        findsOneWidget);
  });

  testWidgets('a notice that comes while the app is open shows at once',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    phone.notify(lidl);
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      BankNotices.channel.name,
      BankNotices.channel.codec.encodeMethodCall(const MethodCall('changed')),
      (_) {},
    );
    await tester.pumpAndSettle();
    expect(find.text('LIDL SRBIJA KD 0123'), findsOneWidget);
  });

  testWidgets('words that are no payment are shown as they came',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    phone.notify('Nova ponuda kredita samo za vas!');
    await reopen(tester);
    expect(find.text('Nova ponuda kredita samo za vas!'), findsOneWidget);
    expect(find.byTooltip('Dodaj trošak'), findsNothing);
    await tester.tap(find.byTooltip('Preskoči'));
    await tester.pumpAndSettle();
    expect(find.byType(BankNoticesCard), findsNothing);
    expect(find.byType(CategoryCard), findsNothing);
  });

  testWidgets('a tap on a payment opens the whole notification under it',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    phone.notify(lidl, title: 'Kupovina karticom');
    await reopen(tester);

    // Closed, the card shows the place and the amount only.
    expect(find.text('LIDL SRBIJA KD 0123'), findsOneWidget);
    expect(find.text(lidl), findsNothing);

    await tester.tap(find.byTooltip('Prikaži celu poruku'));
    await tester.pumpAndSettle();
    expect(find.text('Yettel Bank · 14.12.2026. 09:30'), findsOneWidget);
    expect(find.text('Kupovina karticom'), findsOneWidget);
    expect(find.text(lidl), findsOneWidget);
    // The category and the buttons are still there to finish with.
    expect(find.text('Izaberi kategoriju'), findsOneWidget);
    expect(find.byTooltip('Dodaj trošak'), findsOneWidget);

    await tester.tap(find.byTooltip('Sakrij poruku'));
    await tester.pumpAndSettle();
    expect(find.text(lidl), findsNothing);
  });

  testWidgets('words cut short open in place, with the bank and the time',
      (tester) async {
    final phone = FakePhone(tester);
    await pumpApp(tester);
    const offer = 'Postovani, od danas vam je na raspolaganju nova ponuda '
        'gotovinskog kredita sa fiksnom kamatnom stopom i rokom otplate do '
        '71 meseca, bez troskova obrade zahteva. Vise informacija potrazite '
        'u najblizoj ekspozituri ili u aplikaciji.';
    phone.notify(offer, title: 'UniCredit Bank', bank: 'UniCredit Bank');
    await reopen(tester);

    Text words() => tester.widget<Text>(find.text(offer));
    expect(words().maxLines, 3);

    await tester.tap(find.byTooltip('Prikaži celu poruku'));
    await tester.pumpAndSettle();
    expect(words().maxLines, isNull);
    // Once, not again under itself; the bank's name is not said twice.
    expect(find.text(offer), findsOneWidget);
    expect(find.text('UniCredit Bank · 14.12.2026. 09:30'), findsOneWidget);
    expect(find.text('UniCredit Bank'), findsNothing);
  });
}
