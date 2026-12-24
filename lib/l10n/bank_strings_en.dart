import 'bank_strings.dart';

/// English strings for the expenses offered from the bank's notifications.
mixin BankStringsEn implements BankStrings {
  @override
  String get bankNoticesTitle => 'From bank notifications';
  @override
  String get bankPickCategory => 'Pick a category';
  @override
  String get bankSkipPlace => "Don't count this place";
  @override
  String get bankAddExpense => 'Add expense';
  @override
  String get bankDismiss => 'Skip';
  @override
  String get bankCardPayment => 'Card payment';
  @override
  String get bankShowMessage => 'Show the whole message';
  @override
  String get bankHideMessage => 'Hide the message';
  @override
  String get bankSetting => 'Expenses from bank notifications';
  @override
  String get bankOn => 'On';
  @override
  String get bankOff => 'Off';
  @override
  String get bankAccessMsg =>
      'The app reads only Yettel Bank and UniCredit Bank notifications and turns them into suggested expenses for you to confirm. It does not read or keep any other notification. On the next screen, turn on access for this app.';
  @override
  String get bankOpenSettings => 'Open settings';
}
