import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/income_totals.dart';
import '../models/money_currency.dart';
import '../models/weekly_spending.dart';
import '../theme.dart';
import 'amount_row.dart';
import 'days_chip.dart';

/// The dashboard card for the month's income (salary): how much of it is
/// allocated to categories and paid in fixed costs, and how much is left
/// after spending, one block per currency with an income. What was moved to
/// savings counts in what is left but has no line here; the savings screen
/// shows it. Every
/// dinar is meant to have a place, so money without one is not a line of its
/// own: it shows only as a warning, while there is some. With no income set
/// the card invites the user to enter one.
///
/// The weekly budget lives here too, under each currency's block and looking
/// just like the line above it: what is left of the week in bold, over a bar
/// that fills as the week's money goes. Tapping it edits the budget; with
/// none set there is a link to set one. Leave [onEditWeekly]
/// out to show nothing about the week.
///
/// [resetNote], how long until the month resets, is a small chip beside the
/// income, where the line is empty anyway; with no income set it sits in the
/// header.
class IncomeCard extends StatelessWidget {
  final List<IncomeTotals> totals;
  final VoidCallback onEdit;
  final String? resetNote;

  /// What may be spent in one week, per currency; 0 or absent means not set.
  final Map<MoneyCurrency, double> weeklyBudgets;
  final WeeklySpending week;
  final VoidCallback? onEditWeekly;

  /// Amounts are shown in whole units, so less than half of one is nothing.
  static const double _visibleFrom = 0.5;

  /// The weekly budget's line and bar; tapping it edits the budget.
  static const Key weeklyKey = Key('weeklyBudget');

  const IncomeCard({
    super.key,
    required this.totals,
    required this.onEdit,
    this.resetNote,
    this.weeklyBudgets = const {},
    this.week = WeeklySpending.none,
    this.onEditWeekly,
  });

  bool _hasWeekly(MoneyCurrency c) =>
      onEditWeekly != null && (weeklyBudgets[c] ?? 0) > 0;

  @override
  Widget build(BuildContext context) {
    final pal = palette(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.cardSurface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (totals.isEmpty)
            _prompt(context, pal)
          else ...[
            _header(context, pal),
            for (final (i, block) in totals.indexed) ...[
              if (i > 0) const Divider(height: 32, thickness: 1.5),
              _summary(context, pal, block, first: i == 0),
            ],
          ],
          ..._weekWithoutIncome(context, pal),
        ],
      ),
    );
  }

  Widget _weekly(BuildContext context, AppPalette pal, MoneyCurrency c) {
    final t = AppScope.of(context).strings;
    final budget = weeklyBudgets[c]!;
    final spent = week.inCurrency(c);
    return InkWell(
      key: weeklyKey,
      onTap: onEditWeekly,
      child: _leftOver(
        pal,
        t.leftThisWeek,
        t.money(budget - spent, c),
        used: (spent / budget).clamp(0.0, 1.0),
        over: spent > budget,
      ),
    );
  }

  /// What is left of an amount, in bold, over a bar of how much of it is
  /// used; both turn to the danger color once it is overdrawn.
  Widget _leftOver(
    AppPalette pal,
    String label,
    String value, {
    required double used,
    required bool over,
  }) =>
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AmountRow(
            label,
            value,
            color: over ? pal.danger : pal.positive,
            emphasized: true,
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: used,
              minHeight: 8,
              backgroundColor: pal.subtleFill,
              valueColor:
                  AlwaysStoppedAnimation(over ? pal.danger : pal.green),
            ),
          ),
        ],
      );

  /// What the income blocks do not cover: the weekly budget of a currency
  /// with no income entered, or the link to set a weekly budget at all.
  List<Widget> _weekWithoutIncome(BuildContext context, AppPalette pal) {
    final edit = onEditWeekly;
    if (edit == null) return const [];
    final shown = {for (final x in totals) x.currency};
    final rest = [
      for (final c in MoneyCurrency.values)
        if (_hasWeekly(c) && !shown.contains(c)) c,
    ];
    if (rest.isEmpty && MoneyCurrency.values.any(_hasWeekly)) return const [];
    return [
      for (final c in rest) ...[
        const SizedBox(height: 16),
        _weekly(context, pal, c),
      ],
      if (rest.isEmpty) const SizedBox(height: 8),
      if (rest.isEmpty)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton.icon(
            style: TextButton.styleFrom(
              foregroundColor: pal.green,
              padding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
            ),
            onPressed: edit,
            icon: const Icon(Icons.date_range, size: 18),
            label: Text(AppScope.of(context).strings.setWeeklyBudget),
          ),
        ),
    ];
  }

  Widget _header(BuildContext context, AppPalette pal) {
    final t = AppScope.of(context).strings;
    return Row(
      children: [
        Icon(Icons.payments, color: pal.green),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            t.monthlyIncome,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
        ),
        if (totals.isNotEmpty)
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: const Icon(Icons.edit, size: 20),
            onPressed: onEdit,
          )
        else if (resetNote case final note?)
          DaysChip(text: note),
      ],
    );
  }

  Widget _prompt(BuildContext context, AppPalette pal) {
    final t = AppScope.of(context).strings;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(context, pal),
        const SizedBox(height: 8),
        Text(
          t.incomeEmptyMsg,
          style: TextStyle(fontSize: 14, color: Theme.of(context).hintColor),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          style: FilledButton.styleFrom(backgroundColor: pal.green),
          onPressed: onEdit,
          icon: const Icon(Icons.add),
          label: Text(t.setIncome),
        ),
      ],
    );
  }

  Widget _summary(
    BuildContext context,
    AppPalette pal,
    IncomeTotals x, {
    required bool first,
  }) {
    final t = AppScope.of(context).strings;
    final unallocated = x.unallocated;
    final left = x.left;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // The chip takes the empty end of the income's line; an income too
        // long to share it pushes the chip to a line of its own.
        SizedBox(
          width: double.infinity,
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8,
            runSpacing: 6,
            children: [
              Text(
                t.money(x.income, x.currency),
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: pal.green,
                ),
              ),
              if (first)
                if (resetNote case final note?) DaysChip(text: note),
            ],
          ),
        ),
        const SizedBox(height: 12),
        AmountRow(t.allocated, t.money(x.allocated, x.currency)),
        if (x.fixed != 0) ...[
          const SizedBox(height: 6),
          AmountRow(t.fixedCostsRow, t.money(x.fixed, x.currency)),
        ],
        if (unallocated.abs() >= _visibleFrom) ...[
          const SizedBox(height: 6),
          AmountRow(
            unallocated < 0 ? t.overAllocated : t.unallocated,
            t.money(unallocated.abs(), x.currency),
            color: unallocated < 0 ? pal.danger : pal.warning,
          ),
        ],
        const Divider(height: 24),
        _leftOver(
          pal,
          t.leftOfIncome,
          t.money(left, x.currency),
          used: x.usedShare,
          over: left < 0,
        ),
        if (_hasWeekly(x.currency)) ...[
          const SizedBox(height: 16),
          _weekly(context, pal, x.currency),
        ],
      ],
    );
  }
}
