import 'bank_strings.dart';

/// Serbian strings for the expenses offered from the bank's notifications.
mixin BankStringsSr implements BankStrings {
  @override
  String get bankNoticesTitle => 'Iz obaveštenja banke';
  @override
  String get bankPickCategory => 'Izaberi kategoriju';
  @override
  String get bankSkipPlace => 'Ne računaj ovo mesto';
  @override
  String get bankAddExpense => 'Dodaj trošak';
  @override
  String get bankDismiss => 'Preskoči';
  @override
  String get bankCardPayment => 'Plaćanje karticom';
  @override
  String get bankShowMessage => 'Prikaži celu poruku';
  @override
  String get bankHideMessage => 'Sakrij poruku';
  @override
  String get bankSetting => 'Troškovi iz obaveštenja banke';
  @override
  String get bankOn => 'Uključeno';
  @override
  String get bankOff => 'Isključeno';
  @override
  String get bankAccessMsg =>
      'Aplikacija čita samo obaveštenja Yettel Bank i UniCredit Bank i od njih pravi predloge troškova, koje ti potvrđuješ. Ostala obaveštenja ne čita i ne čuva. Na sledećem ekranu uključi pristup za ovu aplikaciju.';
  @override
  String get bankOpenSettings => 'Otvori podešavanja';
}
