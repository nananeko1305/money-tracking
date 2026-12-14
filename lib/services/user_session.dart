import 'package:cloud_firestore/cloud_firestore.dart';

import 'account_replacer.dart';
import 'live_user_data.dart';
import 'month_closer.dart';
import 'monthly_deposits.dart';
import 'user_collections.dart';
import 'write_errors.dart';

/// Everything the signed-in account needs: where its documents live, the live
/// view of them, the month closer, the automatic savings deposits and the
/// sink for write errors. Created when the account signs in and disposed when
/// it signs out, so nothing of one account outlives it into the next.
class UserSession {
  UserSession({
    required FirebaseFirestore firestore,
    required this.uid,
    this.email,
    DateTime Function()? clock,
  })  : docs = UserCollections(firestore, uid),
        clock = clock ?? DateTime.now {
    live = LiveUserData(docs, clock: clock);
    closer = MonthCloser(live, docs, writes, clock: clock);
    deposits = MonthlyDeposits(live, docs, writes, clock: clock);
    replacer = AccountReplacer(live, docs, writes);
    live.addListener(checkMonth);
    live.start();
  }

  final String uid;
  final String? email;
  final UserCollections docs;

  /// The time the account's month-based work goes by; tests move it.
  final DateTime Function() clock;
  final WriteErrors writes = WriteErrors();
  late final LiveUserData live;
  late final MonthCloser closer;
  late final MonthlyDeposits deposits;
  late final AccountReplacer replacer;

  /// Everything a new calendar month sets off: closing the old budget month
  /// and paying the automatic savings deposits. Safe to call at any time.
  void checkMonth() {
    closer.check();
    deposits.check();
  }

  void dispose() {
    live.removeListener(checkMonth);
    live.dispose();
    writes.dispose();
  }
}
