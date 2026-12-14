import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/bank_notice.dart';
import '../models/bank_payment.dart';
import '../models/category.dart';
import '../services/merchant_rules.dart';
import '../theme.dart';

/// A bank notice waiting on the dashboard, with what was made of it: the
/// payment read from its words (null when none could be) and where payments
/// at that place went the last time (a category id or [MerchantRules.skip]).
class PendingNotice {
  const PendingNotice(this.notice, this.payment, this.remembered);

  final BankNotice notice;
  final BankPayment? payment;
  final String? remembered;
}

/// The payments the bank has notified about, each waiting for one tap: the
/// category is chosen (already, for a place seen before) and the tick adds
/// the expense; the cross lets the notice go. Nothing becomes an expense on
/// its own.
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
            _NoticeRow(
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

class _NoticeRow extends StatefulWidget {
  final PendingNotice item;
  final List<Category> categories;
  final ValueChanged<String> onConfirm;
  final VoidCallback onDismiss;

  const _NoticeRow({
    super.key,
    required this.item,
    required this.categories,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  State<_NoticeRow> createState() => _NoticeRowState();
}

class _NoticeRowState extends State<_NoticeRow> {
  late String? _target = widget.item.remembered;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).strings;
    final pal = palette(context);
    final notice = widget.item.notice;
    final payment = widget.item.payment;
    final dismiss = IconButton(
      tooltip: t.bankDismiss,
      icon: Icon(Icons.close, color: pal.danger),
      onPressed: widget.onDismiss,
    );

    // Not a payment this app can read: the words as they came, to let go.
    if (payment == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                notice.text.isEmpty ? notice.title : notice.text,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 13),
              ),
            ),
            dismiss,
          ],
        ),
      );
    }

    final choices = [
      for (final c in widget.categories)
        if (c.currency == payment.currency) (c.id, c.name),
      (MerchantRules.skip, t.bankSkipPlace),
    ];
    // A remembered category that was deleted since is no choice any more.
    final target = choices.any((c) => c.$1 == _target) ? _target : null;

    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(right: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Text(
                    payment.merchant.isEmpty ? notice.text : payment.merchant,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  t.money(payment.amount, payment.currency),
                  style: const TextStyle(
                      fontSize: 14, fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
          Row(
            children: [
              Expanded(
                child: DropdownButton<String>(
                  value: target,
                  isExpanded: true,
                  hint: Text(t.bankPickCategory),
                  items: [
                    for (final (id, name) in choices)
                      DropdownMenuItem(
                        value: id,
                        child: Text(name, overflow: TextOverflow.ellipsis),
                      ),
                  ],
                  onChanged: (id) => setState(() => _target = id),
                ),
              ),
              IconButton(
                tooltip: t.bankAddExpense,
                icon: const Icon(Icons.check_circle),
                color: pal.green,
                onPressed:
                    target == null ? null : () => widget.onConfirm(target),
              ),
              dismiss,
            ],
          ),
        ],
      ),
    );
  }
}
