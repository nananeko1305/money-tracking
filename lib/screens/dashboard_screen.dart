import 'package:flutter/material.dart';

import '../app_scope.dart';
import '../models/bank_notice.dart';
import '../models/budget_totals.dart';
import '../models/category.dart';
import '../models/currency_sums.dart';
import '../models/income_totals.dart';
import '../models/money_currency.dart';
import '../models/pending_notice.dart';
import '../models/weekly_spending.dart';
import '../services/bank_notice_parser.dart';
import '../services/bank_notices.dart';
import '../services/budget_repository.dart';
import '../services/fixed_cost_repository.dart';
import '../services/merchant_rules.dart';
import '../services/savings_repository.dart';
import '../theme.dart';
import '../widgets/bank_notices_card.dart';
import '../widgets/category_card.dart';
import '../widgets/category_form_dialog.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/currency_amounts_dialog.dart';
import '../widgets/income_card.dart';
import '../widgets/weekly_overrun_warning.dart';
import 'category_detail_screen.dart';

class DashboardScreen extends StatefulWidget {
  final BudgetRepository storage;
  final SavingsRepository savings;
  final FixedCostRepository fixedCosts;

  /// Where the places of bank payments are remembered, and the notices
  /// themselves; see [BankNoticesCard].
  final MerchantRules merchantRules;
  final BankNotices bankNotices;

  const DashboardScreen({
    super.key,
    required this.storage,
    required this.savings,
    required this.fixedCosts,
    required this.merchantRules,
    this.bankNotices = const BankNotices(),
  });

  @override
  State<DashboardScreen> createState() => DashboardScreenState();
}

class DashboardScreenState extends State<DashboardScreen>
    with WidgetsBindingObserver {
  static const BankNoticeParser _bankParser = BankNoticeParser();

  List<Category> _categories = [];
  List<PendingNotice> _bankNotices = const [];
  Map<MoneyCurrency, double> _incomes = const {};
  Map<MoneyCurrency, double> _savedThisMonth = const {};
  Map<MoneyCurrency, double> _fixed = const {};
  Map<MoneyCurrency, double> _weeklyBudgets = const {};
  WeeklySpending _week = WeeklySpending.none;
  int _daysRemaining = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    // Follows every change, including the ones made on another phone. All
    // the repositories sit on the same live data, so one listener covers them.
    widget.storage.changes.addListener(reload);
    WidgetsBinding.instance.addObserver(this);
    reload();
    _loadBankNotices();
    widget.bankNotices.onArrival(_loadBankNotices);
  }

  @override
  void dispose() {
    widget.bankNotices.onArrival(null);
    WidgetsBinding.instance.removeObserver(this);
    widget.storage.changes.removeListener(reload);
    super.dispose();
  }

  /// A bank notice may have arrived while the app was in the background.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _loadBankNotices();
  }

  /// Asks the phone on its own, apart from [reload]: the budget never waits
  /// for the phone's answer.
  Future<void> _loadBankNotices() async {
    final notices = await widget.bankNotices.pending();
    final rules = notices.isEmpty
        ? const <String, String>{}
        : await widget.merchantRules.load();
    if (!mounted) return;
    setState(() {
      _bankNotices = [for (final notice in notices) _pending(notice, rules)];
    });
  }

  PendingNotice _pending(BankNotice notice, Map<String, String> rules) {
    final payment = _bankParser.parse(notice);
    return PendingNotice(notice, payment, rules[payment?.merchantKey]);
  }

  /// Adds the payment to the chosen category, or just lets it go for a place
  /// that is not to be counted, and remembers the choice for that place.
  Future<void> _confirmBankNotice(PendingNotice item, String target) async {
    final t = AppScope.of(context).strings;
    final payment = item.payment!;
    await widget.merchantRules.remember(payment.merchantKey, target);
    final category = target == MerchantRules.skip
        ? null
        : _categories.where((c) => c.id == target).firstOrNull;
    final over = category == null
        ? null
        : _week.overrunAfter(category, payment.amount,
            budget: _weeklyBudgets[category.currency] ?? 0);
    if (category != null) {
      await widget.storage.addExpense(
        category.id,
        payment.amount,
        payment.merchant.isEmpty ? t.bankCardPayment : payment.merchant,
        date: item.notice.postedAt,
      );
    }
    await widget.bankNotices.markDone([item.notice.id]);
    await _loadBankNotices();
    await reload();
    if (category != null && over != null && mounted) {
      showWeeklyOverrunWarning(context, category, over);
    }
  }

  Future<void> _dismissBankNotice(PendingNotice item) async {
    await widget.bankNotices.markDone([item.notice.id]);
    await _loadBankNotices();
  }

  Future<void> reload() async {
    final cats = await widget.storage.currentCategories();
    final incomes = await widget.storage.monthlyIncomes();
    final saved = await widget.savings.netSavedInMonth(DateTime.now());
    final fixed = await widget.fixedCosts.fixedCosts();
    final weeklyBudgets = await widget.storage.weeklyBudgets();
    final week = await widget.storage.weeklySpending();
    if (!mounted) return;
    setState(() {
      _categories = cats;
      _incomes = incomes;
      _savedThisMonth = saved;
      _fixed = sumByCurrency(fixed, (c) => c.currency, (c) => c.amount);
      _weeklyBudgets = weeklyBudgets;
      _week = week;
      _daysRemaining = widget.storage.daysUntilReset();
      _loading = false;
    });
  }

  Future<void> _editIncome() async {
    final t = AppScope.of(context).strings;
    final incomes = await showCurrencyAmountsDialog(context,
        title: t.monthlyIncome,
        hint: t.incomeHint,
        help: t.incomeHelp,
        current: _incomes);
    if (incomes == null) return;
    await widget.storage.setMonthlyIncome(
      rsd: incomes[MoneyCurrency.rsd] ?? 0,
      eur: incomes[MoneyCurrency.eur] ?? 0,
    );
    await reload();
  }

  Future<void> _editWeeklyBudget() async {
    final t = AppScope.of(context).strings;
    final budgets = await showCurrencyAmountsDialog(context,
        title: t.weeklyBudget,
        hint: t.weeklyBudgetHint,
        help: t.weeklyBudgetHelp,
        current: _weeklyBudgets);
    if (budgets == null) return;
    await widget.storage.setWeeklyBudget(
      rsd: budgets[MoneyCurrency.rsd] ?? 0,
      eur: budgets[MoneyCurrency.eur] ?? 0,
    );
    await reload();
  }

  Future<void> _addCategory() async {
    final result = await showCategoryFormDialog(context);
    if (result == null) return;
    await widget.storage.addCategory(result.name, result.budget,
        currency: result.currency, weeklyLimit: result.weeklyLimit);
    await reload();
  }

  Future<void> _editCategory(Category category) async {
    final result = await showCategoryFormDialog(context, existing: category);
    if (result == null) return;
    await widget.storage.updateCategory(category.id,
        name: result.name,
        budget: result.budget,
        weeklyLimit: result.weeklyLimit,
        currency: result.currency);
    await reload();
  }

  Future<void> _deleteCategory(Category category) async {
    final t = AppScope.of(context).strings;
    final confirmed = await showConfirmDialog(
      context,
      title: t.deleteCategoryTitle,
      message: t.deleteCategoryMsg(category.name),
      confirmLabel: t.delete,
      cancelLabel: t.cancel,
      destructive: true,
    );
    if (!confirmed) return;
    await widget.storage.deleteCategory(category.id);
    await reload();
  }

  /// Records the expense, then warns if it went past a weekly limit.
  Future<void> _addExpense(Category category, double amount, String desc) async {
    final over = _week.overrunAfter(category, amount,
        budget: _weeklyBudgets[category.currency] ?? 0);
    await widget.storage.addExpense(category.id, amount, desc);
    await reload();
    if (mounted) showWeeklyOverrunWarning(context, category, over);
  }

  Future<void> _openDetail(Category category) async {
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => CategoryDetailScreen(
          storage: widget.storage,
          categoryId: category.id,
        ),
      ),
    );
    await reload();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppScope.of(context).strings;
    final pal = palette(context);

    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }

    final budgets = BudgetTotals.of(_categories);

    return RefreshIndicator(
      onRefresh: () {
        _loadBankNotices();
        return reload();
      },
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          if (_bankNotices.isNotEmpty) ...[
            BankNoticesCard(
              notices: _bankNotices,
              categories: _categories,
              onConfirm: _confirmBankNotice,
              onDismiss: _dismissBankNotice,
            ),
            const SizedBox(height: 16),
          ],
          IncomeCard(
            resetNote: t.daysUntilReset(_daysRemaining),
            totals: IncomeTotals.of(
              incomeIn: (c) => _incomes[c] ?? 0,
              budgets: budgets,
              fixed: _fixed,
              saved: _savedThisMonth,
            ),
            onEdit: _editIncome,
            weeklyBudgets: _weeklyBudgets,
            week: _week,
            onEditWeekly: _editWeeklyBudget,
          ),
          const SizedBox(height: 16),
          ..._categories.map((category) => CategoryCard(
                category: category,
                weekSpent: _week.inCategory(category.id),
                onTap: () => _openDetail(category),
                onEdit: () => _editCategory(category),
                onDelete: () => _deleteCategory(category),
                onAddExpense: (amount, desc) =>
                    _addExpense(category, amount, desc),
              )),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: _addCategory,
            icon: const Icon(Icons.add),
            label: Text(t.addCategory),
            style: OutlinedButton.styleFrom(
              foregroundColor: pal.green,
              side: BorderSide(color: pal.green, width: 2),
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
