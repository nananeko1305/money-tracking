import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// Remembers where the payments at each place go: the category the user
/// picked for it, or [skip] for a place that is never an expense (the rent,
/// a transfer to savings). Kept on the phone, per account, since the bank's
/// notifications come to this phone only.
class MerchantRules {
  const MerchantRules(this._uid);

  final String _uid;

  /// Stands in for a category id: payments at the place are not counted.
  static const String skip = '-';

  String get _key => 'bank_merchant_rules_$_uid';

  /// Place (see BankPayment.merchantKey) to category id or [skip].
  Future<Map<String, String>> load() async {
    final prefs = await SharedPreferences.getInstance();
    final json = prefs.getString(_key);
    if (json == null) return {};
    return (jsonDecode(json) as Map<String, dynamic>).cast<String, String>();
  }

  Future<void> remember(String merchantKey, String target) async {
    if (merchantKey.isEmpty) return;
    final rules = await load();
    rules[merchantKey] = target;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key, jsonEncode(rules));
  }
}
