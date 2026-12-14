import '../models/month_key.dart';
import '../models/savings_fund.dart';
import '../models/transaction.dart';
import 'app_data_encoder.dart';
import 'batch_commits.dart';
import 'live_user_data.dart';
import 'user_collections.dart';
import 'write_errors.dart';

/// Pays the automatic monthly deposit of every savings fund that has one:
/// once the calendar reaches a month the fund is not settled for, the amount
/// is recorded as a deposit dated the first of that month. Months the app
/// was never opened in are caught up the same way.
///
/// The entry's id is the fund plus the month, so two phones paying the same
/// month write the same entry instead of two. The fund remembers the last
/// month it is settled for, so an automatic deposit the user deleted stays
/// deleted.
class MonthlyDeposits {
  MonthlyDeposits(
    this._live,
    this._docs,
    this._writes, {
    this._encoder = const AppDataEncoder(),
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  /// A fund left alone for longer than this is caught up for the last
  /// [longestCatchUp] months only.
  static const int longestCatchUp = 12;

  final LiveUserData _live;
  final UserCollections _docs;
  final WriteErrors _writes;
  final AppDataEncoder _encoder;
  final DateTime Function() _clock;

  /// Repeated checks (every data change, every app resume) must pay a fund's
  /// month once per session: "fundId/month".
  final Set<String> _paid = {};

  void check() {
    final data = _live.data;
    // Only on the server's word: a cache from last month cannot know that
    // the other phone has paid already, or that the deposit was switched off.
    if (data == null || !_live.confirmedByServer) return;
    final current = monthKey(_clock());

    final ops = <BatchOp>[];
    for (final fund in data.savingsFunds) {
      final through = fund.depositedThrough;
      if (!fund.hasMonthlyDeposit || through == null) continue;
      final due = _monthsAfter(through, current);
      if (due.isEmpty || !_paid.add('${fund.id}/$current')) continue;
      for (final month in due) {
        ops.add(_deposit(fund, month));
      }
      ops.add((b) => b.update(
          _docs.savingsFunds.doc(fund.id), {'depositedThrough': current}));
    }
    if (ops.isNotEmpty) commitInBatches(_docs, _writes, ops);
  }

  BatchOp _deposit(SavingsFund fund, String month) {
    final entry = Transaction(
      id: fund.autoDepositId(month),
      amount: fund.monthlyDeposit,
      // Left empty: the screens name an automatic deposit in their language.
      description: '',
      date: monthStart(month)!.toIso8601String(),
      currency: fund.currency,
    );
    return (b) => b.set(_docs.savingsEntries.doc(entry.id),
        _encoder.savingsEntry(entry, fundId: fund.id));
  }

  /// The months after [through] up to and including [current], oldest first
  /// and at most [longestCatchUp]; empty when [through] is not behind.
  static List<String> _monthsAfter(String through, String current) {
    final from = monthStart(through);
    final to = monthStart(current);
    if (from == null || to == null || !from.isBefore(to)) return const [];
    final months = <String>[];
    for (var m = to;
        m.isAfter(from) && months.length < longestCatchUp;
        m = DateTime(m.year, m.month - 1)) {
      months.add(monthKey(m));
    }
    return months.reversed.toList();
  }
}
