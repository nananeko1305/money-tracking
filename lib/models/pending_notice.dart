import 'bank_notice.dart';
import 'bank_payment.dart';

/// A bank notice waiting on the dashboard, with what was made of it: the
/// payment read from its words (null when none could be) and where payments
/// at that place went the last time (a category id or `MerchantRules.skip`).
class PendingNotice {
  const PendingNotice(this.notice, this.payment, this.remembered);

  final BankNotice notice;
  final BankPayment? payment;
  final String? remembered;
}
