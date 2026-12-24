import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/category.dart';
import '../models/pending_notice.dart';
import '../services/merchant_rules.dart';
import '../theme.dart';
import 'bank_notice_row.dart';

/// The payments the bank has notified about, each waiting for one tap: the
/// category is chosen (already, for a place seen before) and the tick adds
/// the expense; the cross lets the notice go. Nothing becomes an expense on
/// its own. Each one is a [BankNoticeRow].
class BankNoticesCard extends StatelessWidget {
  final List<PendingNotice> notices;
  final List<Category> categories;

  /// [target] is a category id, or [MerchantRules.skip] for a place whose
  /// payments are not to be counted.
  final void Function(PendingNotice notice, String target) onConfirm;
  final void Function(PendingNotice notice) onDismiss;

  const BankNoticesCard({
    super.key,
    required this.notices,
    required this.categories,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).strings;
    final pal = palette(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 8, 8),
      decoration: BoxDecoration(
        color: pal.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notifications_active, color: pal.green),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  t.bankNoticesTitle,
                  style: const TextStyle(
                      fontSize: 16, fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
          for (final (i, item) in notices.indexed) ...[
            if (i > 0) const Divider(height: 8, endIndent: 8),
            BankNoticeRow(
              key: ValueKey(item.notice.id),
              item: item,
              categories: categories,
              onConfirm: (target) => onConfirm(item, target),
              onDismiss: () => onDismiss(item),
            ),
          ],
        ],
      ),
    );
  }
}
