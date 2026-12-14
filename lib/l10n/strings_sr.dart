import 'account_strings_sr.dart';
import 'bank_strings_sr.dart';
import 'checklist_strings_sr.dart';
import 'fixed_cost_strings_sr.dart';
import 'income_strings_sr.dart';
import 'loan_strings_sr.dart';
import 'savings_strings_sr.dart';
import 'share_strings_sr.dart';
import 'strings.dart';
import 'weekly_strings_sr.dart';

/// Serbian (Latin) translations.
class StringsSr extends AppStrings
    with
        IncomeStringsSr,
        WeeklyStringsSr,
        FixedCostStringsSr,
        SavingsStringsSr,
        LoanStringsSr,
        AccountStringsSr,
        ChecklistStringsSr,
        ShareStringsSr,
        BankStringsSr {
  const StringsSr();

  @override
  String get localeCode => 'sr';
  @override
  String get appName => 'Money Tracking';
  @override
  String get navBudget => 'Budžet';
  @override
  String get navReports => 'Izveštaji';
  @override
  String get totalBudget => 'Ukupan budžet:';
  @override
  String get totalSpent => 'Ukupno potrošeno:';
  @override
  String get remaining => 'Preostalo:';
  @override
  String get spent => 'Potrošeno:';
  @override
  String get budget => 'Budžet:';
  @override
  String get addCategory => 'Dodaj kategoriju';
  @override
  String get newCategory => 'Nova kategorija';
  @override
  String get editCategory => 'Izmeni kategoriju';
  @override
  String get name => 'Naziv';
  @override
  String get nameHint => 'npr. Hrana';
  @override
  String get budgetHint => 'npr. 40000';
  @override
  String get cancel => 'Otkaži';
  @override
  String get save => 'Sačuvaj';
  @override
  String get invalidCategory => 'Unesi validan naziv i budžet';
  @override
  String get deleteCategoryTitle => 'Obriši kategoriju';
  @override
  String get delete => 'Obriši';
  @override
  String get amountHint => 'Iznos';
  @override
  String get descHint => 'Opis (opciono)';
  @override
  String get invalidAmount => 'Unesi validan iznos';
  @override
  String get expense => 'Trošak';
  @override
  String get noTransactions => 'Nema zabeleženih troškova';
  @override
  String get categoryNotFound => 'Kategorija nije pronađena';
  @override
  String get reportsTitle => 'Izveštaji';
  @override
  String get archiveSubtitle => 'Arhiva mesečnih budžeta (poslednja godina)';
  @override
  String get noReports => 'Nema sačuvanih izveštaja';
  @override
  String get noReportsSub => 'Izveštaji se automatski čuvaju svakog 1. u mesecu';
  @override
  String get remainingAtEnd => 'Preostalo na kraju:';
  @override
  String get byCategory => 'Po kategorijama:';
  @override
  String get settingsSection => 'Podešavanja';
  @override
  String get language => 'Jezik';
  @override
  String get theme => 'Tema';
  @override
  String get themeSystem => 'Sistemska';
  @override
  String get themeLight => 'Svetla';
  @override
  String get themeDark => 'Tamna';
  @override
  String get notNow => 'Ne sada';
  @override
  String get updateAvailableTitle => 'Nova verzija';
  @override
  String get download => 'Preuzmi';
  @override
  String get howItWorks => 'Kako radi';
  @override
  String get onbWelcomeTitle => 'Dobrodošli 👋';
  @override
  String get onbWelcomeBody =>
      'Money Tracking vam pomaže da pratite mesečni budžet. Podaci se čuvaju na vašem nalogu, vidljivi su samo vama na svakom telefonu na kom se prijavite, i aplikacija radi i bez interneta.';
  @override
  String get onbCategoriesTitle => 'Napravite kategorije';
  @override
  String get onbCategoriesBody =>
      'Dodajte kategorije poput Hrane ili Prevoza i zadajte mesečni budžet za svaku.';
  @override
  String get onbExpensesTitle => 'Beležite troškove';
  @override
  String get onbExpensesBody =>
      'Upisujte troškove u kategoriju. Aplikacija prati potrošeno i preostalo, uz jasnu traku napretka.';
  @override
  String get onbReportsTitle => 'Izveštaji';
  @override
  String get onbReportsBody =>
      'Svakog 1. u mesecu budžet se arhivira kao izveštaj, pa uvek možete da pogledate kako su prošli prethodni meseci.';
  @override
  String get onbMoneyTitle => 'Prihod, štednja i pozajmice';
  @override
  String get onbMoneyBody =>
      'Unesite mesečni prihod i rasporedite ga po kategorijama. U Štednji vodite svoje fondove, a u Pozajmicama ko kome duguje.';
  @override
  String get onbSkip => 'Preskoči';
  @override
  String get onbNext => 'Dalje';
  @override
  String get onbStart => 'Kreni';

  @override
  List<String> get monthNames => const [
        'Januar', 'Februar', 'Mart', 'April', 'Maj', 'Jun',
        'Jul', 'Avgust', 'Septembar', 'Oktobar', 'Novembar', 'Decembar',
      ];
  @override
  String get currency => 'din';
  @override
  String get dinars => 'Dinari';
  @override
  String get euros => 'Evri';

  @override
  String daysUntilReset(int n) => '$n ${n == 1 ? 'dan' : 'dana'} do reseta';

  @override
  String deleteCategoryMsg(String categoryName) =>
      'Da li si siguran da želiš da obrišeš "$categoryName"?';

  @override
  String updateAvailableMsg(String version) =>
      'Dostupna je nova verzija ($version). Preuzmi je sada?';

  @override
  String savedOn(String isoDate) => 'Sačuvano: ${date(isoDate)}';

  @override
  String spentPercent(String percent) => 'Potrošeno: $percent%';
}
