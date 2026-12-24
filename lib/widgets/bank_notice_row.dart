import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/category.dart';
import '../models/pending_notice.dart';
import '../services/merchant_rules.dart';
import '../theme.dart';
import 'bank_notice_details.dart';

/// One waiting bank notice: what was paid and where, the category it goes
/// to, the tick that adds it and the cross that lets it go. Its first line
/// is cut short to keep the card small; tapping it opens the whole
/// notification under it, and tapping again closes it.
class BankNoticeRow extends StatefulWidget {
  final PendingNotice item;
  final List<Category> categories;

  /// Called with a category id, or [MerchantRules.skip].
  final ValueChanged<String> onConfirm;
  final VoidCallback onDismiss;

  const BankNoticeRow({
    super.key,
    required this.item,
    required this.categories,
    required this.onConfirm,
    required this.onDismiss,
  });

  @override
  State<BankNoticeRow> createState() => _BankNoticeRowState();
}

class _BankNoticeRowState extends State<BankNoticeRow> {
  late String? _target = widget.item.remembered;
  bool _open = false;

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).strings;
    final pal = palette(context);
    final notice = widget.item.notice;
    final payment = widget.item.payment;
    // The first line is the place when the bank named one, otherwise the
    // notification's own words.
    final place = payment?.merchant ?? '';
    final ownWords = place.isEmpty;
    final words = notice.text.isEmpty ? notice.title : notice.text;

    final dismiss = IconButton(
      tooltip: t.bankDismiss,
      icon: Icon(Icons.close, color: pal.danger),
      onPressed: widget.onDismiss,
    );

    final headline = InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => setState(() => _open = !_open),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Text(
                ownWords ? words : place,
                // Its own words open in place; a place stays a short label
                // and the words come under it.
                maxLines: ownWords && _open ? null : (payment == null ? 3 : 2),
                overflow: ownWords && _open ? null : TextOverflow.ellipsis,
                style: payment == null
                    ? const TextStyle(fontSize: 13)
                    : const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w600),
              ),
            ),
            if (payment != null) ...[
              const SizedBox(width: 8),
              Text(
                t.money(payment.amount, payment.currency),
                style:
                    const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
              ),
            ],
            const SizedBox(width: 4),
            Tooltip(
              message: _open ? t.bankHideMessage : t.bankShowMessage,
              child: Icon(
                _open ? Icons.expand_less : Icons.expand_more,
                size: 20,
                color: Theme.of(context).hintColor,
              ),
            ),
          ],
        ),
      ),
    );

    final details = AnimatedSize(
      duration: const Duration(milliseconds: 180),
      alignment: Alignment.topCenter,
      child: _open
          ? BankNoticeDetails(notice: notice, showText: !ownWords)
          : const SizedBox(width: double.infinity),
    );

    // Not a payment this app can read: the words as they came, to let go.
    if (payment == null) {
      return Padding(
        padding: const EdgeInsets.only(top: 2),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // The cross stays by the first line when the words open up.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [Expanded(child: headline), dismiss],
            ),
            details,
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
      padding: const EdgeInsets.only(top: 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // The arrow stands over the middle of the buttons under it.
          Padding(padding: const EdgeInsets.only(right: 14), child: headline),
          details,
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
