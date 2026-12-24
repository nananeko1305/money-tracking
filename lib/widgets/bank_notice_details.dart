import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/bank_notice.dart';
import '../theme.dart';

/// The whole of a bank notification, as it came: which bank and when, its
/// title and its words, none of them cut short. Leave [showText] off where
/// the words already stand in full beside it.
class BankNoticeDetails extends StatelessWidget {
  final BankNotice notice;
  final bool showText;

  const BankNoticeDetails({
    super.key,
    required this.notice,
    this.showText = true,
  });

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).strings;
    final pal = palette(context);
    final when = t.dateTime(notice.postedAt.toIso8601String());
    final title = notice.title.trim();
    // A title that only repeats the bank's name says nothing new, and one
    // without words under it is what the row shows already.
    final hasTitle = title.isNotEmpty &&
        notice.text.isNotEmpty &&
        title.toLowerCase() != notice.bank.toLowerCase();

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(right: 8, bottom: 4),
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: pal.subtleFill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            notice.bank.isEmpty ? when : '${notice.bank} · $when',
            style: TextStyle(fontSize: 12, color: Theme.of(context).hintColor),
          ),
          if (hasTitle) ...[
            const SizedBox(height: 6),
            Text(
              title,
              style:
                  const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
            ),
          ],
          if (showText && notice.text.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              notice.text,
              style: const TextStyle(fontSize: 13, height: 1.35),
            ),
          ],
        ],
      ),
    );
  }
}
