import 'income_strings.dart';

/// Serbian (Latin) income strings.
mixin IncomeStringsSr implements IncomeStrings {
  @override
  String get monthlyIncome => 'Mesečni prihod';
  @override
  String get incomeHelp => 'Plata i ostali prihodi za mesec';
  @override
  String get incomeHint => 'npr. 120000';
  @override
  String get setIncome => 'Unesi prihod';
  @override
  String get incomeEmptyMsg =>
      'Unesi platu ili ukupan budžet za mesec, pa ga rasporedi po kategorijama.';
  @override
  String get allocated => 'Raspoređeno u kategorije:';
  @override
  String get unallocated => 'Još nije raspoređeno:';
  @override
  String get overAllocated => 'Raspoređeno previše:';
  @override
  String get leftOfIncome => 'Preostalo od prihoda:';
  @override
  String get reportIncome => 'Prihod:';
  @override
  String get reportSaved => 'Ušteđeno:';
}
