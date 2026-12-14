import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/utils/platform_helper.dart';
import '../../core/widgets/widgets.dart';
import 'add_expense_sheet.dart';

enum _ExpenseSort { newest, highest, lowest }

class ExpenseScreen extends StatefulWidget {
  const ExpenseScreen({super.key});

  @override
  State<ExpenseScreen> createState() => _ExpenseScreenState();
}

class _ExpenseScreenState extends State<ExpenseScreen> {
  late int _year;
  late int _month;
  String? _categoryFilter;
  String _searchQuery = '';
  _ExpenseSort _sort = _ExpenseSort.newest;

  @override
  void initState() {
    super.initState();
    final now = DateTime.now();
    _year = now.year;
    _month = now.month;
  }

  void _shiftMonth(int delta) {
    final next = DateTime(_year, _month + delta, 1);
    setState(() {
      _year = next.year;
      _month = next.month;
    });
  }

  Future<void> _editBudget(BuildContext context, ExpenseProvider provider) async {
    final entered = await showDaeriInputDialog(
      context,
      title: 'monthly budget',
      initialValue: provider.monthlyBudget > 0
          ? formatThousands(provider.monthlyBudget)
          : '',
      prefixText: 'rp ',
      hintText: 'leave empty to disable',
      keyboardType: TextInputType.number,
      inputFormatters: const [ThousandsSeparatorInputFormatter()],
    );
    if (entered == null) return;
    final raw = entered.replaceAll(RegExp(r'[^0-9]'), '');
    final val = int.tryParse(raw) ?? 0;
    await provider.setMonthlyBudget(val);
    if (context.mounted) {
      DaeriToast.show(
        context,
        message: val > 0
            ? 'budget set to ${formatRupiah(val)}'
            : 'monthly budget cleared',
      );
    }
  }

  String _dayHeader(DateTime dt) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(dt.year, dt.month, dt.day);
    if (day == today) return 'today';
    if (day == today.subtract(const Duration(days: 1))) return 'yesterday';
    return DateFormat('EEE, MMM d').format(day).toLowerCase();
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final monthExpenses = provider.expensesForMonth(_year, _month);
    final monthTotal = provider.totalForMonth(_year, _month);
    final catTotals = provider.categoryTotalsForMonth(_year, _month);

    final filtered = monthExpenses.where((e) {
      if (_categoryFilter != null && e.categoryId != _categoryFilter) {
        return false;
      }
      if (_searchQuery.isNotEmpty) {
        final q = _searchQuery.toLowerCase();
        final matchTitle = e.title.toLowerCase().contains(q);
        final matchNote = (e.note ?? '').toLowerCase().contains(q);
        if (!matchTitle && !matchNote) return false;
      }
      return true;
    }).toList();

    switch (_sort) {
      case _ExpenseSort.newest:
        filtered.sort((a, b) => b.spentAt.compareTo(a.spentAt));
      case _ExpenseSort.highest:
        filtered.sort((a, b) => b.amount.compareTo(a.amount));
      case _ExpenseSort.lowest:
        filtered.sort((a, b) => a.amount.compareTo(b.amount));
    }

    // Group filtered by date
    final grouped = <String, List<ExpenseModel>>{};
    for (final e in filtered) {
      final key = DateFormat('yyyy-MM-dd').format(e.spentAt);
      grouped.putIfAbsent(key, () => []).add(e);
    }

    final monthLabel =
        DateFormat('MMM yyyy').format(DateTime(_year, _month)).toLowerCase();
    final budget = provider.monthlyBudget;
    final budgetRatio =
        budget > 0 ? (monthTotal / budget).clamp(0.0, 1.0) : 0.0;
    final overBudget = budget > 0 && monthTotal > budget;
    final nearBudget = budget > 0 && monthTotal >= (budget * 0.8) && !overBudget;

    final daysInMonth = DateTime(_year, _month + 1, 0).day;
    final now = DateTime.now();
    final elapsedDays = (_year == now.year && _month == now.month)
        ? now.day.clamp(1, daysInMonth)
        : daysInMonth;
    final dailyAvg = elapsedDays > 0 ? (monthTotal / elapsedDays).round() : 0;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: const Text('expenses'),
        actions: [
          IconButton(
            tooltip: 'monthly budget',
            icon: const Icon(CupertinoIcons.slider_horizontal_3, size: 20),
            onPressed: () => _editBudget(context, provider),
          ),
          IconButton(
            tooltip: 'export summary',
            icon: const Icon(CupertinoIcons.share, size: 20),
            onPressed: () async {
              final md = provider.exportMonthSummaryMarkdown(_year, _month);
              await PlatformHelper.shareOrCopyText(
                context,
                text: md,
                subject: 'daeri expense summary',
              );
            },
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => AddExpenseSheet.show(context),
        backgroundColor: AppColors.roseDark,
        foregroundColor: Colors.white,
        child: const Icon(CupertinoIcons.add),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 88),
        children: [
          // Month switcher & total summary card
          DaeriCard(
            color: AppColors.lavender.withAlpha(55),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _shiftMonth(-1),
                      icon: const Icon(CupertinoIcons.chevron_left, size: 18),
                    ),
                    Text(
                      monthLabel,
                      style: AppTextStyles.titleMedium.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    IconButton(
                      visualDensity: VisualDensity.compact,
                      onPressed: () => _shiftMonth(1),
                      icon: const Icon(CupertinoIcons.chevron_right, size: 18),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Center(
                  child: Text(
                    formatRupiah(monthTotal),
                    style: AppTextStyles.displayLarge.copyWith(
                      fontSize: 26,
                      color: overBudget
                          ? AppColors.error
                          : context.daeriColors.textPrimary,
                    ),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'today ${formatRupiah(provider.todayTotal)} · avg ${formatRupiah(dailyAvg)}/day',
                      style: AppTextStyles.caption.copyWith(
                        color: context.daeriColors.textSecondary,
                      ),
                    ),
                  ],
                ),
                if (budget > 0) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: budgetRatio,
                      minHeight: 8,
                      backgroundColor: context.isDark
                          ? Colors.white.withAlpha(35)
                          : Colors.white.withAlpha(180),
                      valueColor: AlwaysStoppedAnimation<Color>(
                        overBudget
                            ? AppColors.error
                            : (nearBudget
                                ? AppColors.amberDark
                                : AppColors.sageDark),
                      ),
                    ),
                  ),
                  const SizedBox(height: 5),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          overBudget
                              ? 'over budget by ${formatRupiah(monthTotal - budget)}'
                              : '${formatRupiah(budget - monthTotal)} left',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.caption.copyWith(
                            color: overBudget
                                ? AppColors.error
                                : context.daeriColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'budget ${formatRupiah(budget)}',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),

          // Category Breakdown
          if (catTotals.isNotEmpty) ...[
            const SizedBox(height: 14),
            DaeriCard(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('by category', style: AppTextStyles.labelLarge),
                      if (_categoryFilter != null)
                        GestureDetector(
                          onTap: () => setState(() => _categoryFilter = null),
                          child: Text(
                            'clear filter',
                            style: AppTextStyles.labelSmall.copyWith(
                              color: AppColors.roseDark,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ...catTotals.entries.take(5).map((entry) {
                    final cat = provider.categoryById(entry.key);
                    final ratio =
                        monthTotal > 0 ? (entry.value / monthTotal) : 0.0;
                    final pct = (ratio * 100).round();
                    final selected = _categoryFilter == cat.id;
                    return GestureDetector(
                      onTap: () => setState(
                        () => _categoryFilter = selected ? null : cat.id,
                      ),
                      child: Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: Column(
                          children: [
                            Row(
                              children: [
                                Icon(
                                  cat.iconData,
                                  size: 14,
                                  color: Color(cat.color),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    cat.name,
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: selected
                                          ? AppColors.roseDark
                                          : context.daeriColors.textPrimary,
                                      fontWeight: selected
                                          ? FontWeight.w800
                                          : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${formatRupiah(entry.value)} ($pct%)',
                                  style: AppTextStyles.caption.copyWith(
                                    color: context.daeriColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 4),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(6),
                              child: LinearProgressIndicator(
                                value: ratio,
                                minHeight: 6,
                                backgroundColor: context.daeriColors.surfaceAlt,
                                valueColor: AlwaysStoppedAnimation<Color>(
                                  Color(cat.color),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ],

          const SizedBox(height: 14),

          // Search + Sort & Payment Filter
          TextField(
            onChanged: (v) => setState(() => _searchQuery = v.trim()),
            decoration: const InputDecoration(
              prefixIcon: Icon(CupertinoIcons.search, size: 18),
              hintText: 'search expenses...',
              isDense: true,
            ),
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ..._ExpenseSort.values.map((s) {
                  final active = _sort == s;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(() => _sort = s),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.lavenderDark
                              : context.daeriColors.cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active
                                ? AppColors.lavenderDark
                                : context.daeriColors.divider,
                          ),
                        ),
                        child: Text(
                          s.name,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: active
                                ? Colors.white
                                : context.daeriColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
                const SizedBox(width: 6),
                ...provider.categories.map((cat) {
                  final active = _categoryFilter == cat.id;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: GestureDetector(
                      onTap: () => setState(
                        () => _categoryFilter = active ? null : cat.id,
                      ),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: active
                              ? AppColors.roseDark
                              : context.daeriColors.cardBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active
                                ? AppColors.roseDark
                                : context.daeriColors.divider,
                          ),
                        ),
                        child: Text(
                          cat.name,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: active
                                ? Colors.white
                                : context.daeriColors.textSecondary,
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),

          const SizedBox(height: 14),

          if (filtered.isEmpty)
            DaeriCard(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'no expenses recorded for $monthLabel',
                    style: AppTextStyles.caption,
                  ),
                ),
              ),
            )
          else
            ...grouped.entries.map((entry) {
              final dayItems = entry.value;
              final daySubtotal =
                  dayItems.fold<int>(0, (sum, e) => sum + e.amount);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 6, 4, 6),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          _dayHeader(dayItems.first.spentAt),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.daeriColors.textSecondary,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          formatRupiah(daySubtotal),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.daeriColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  ...dayItems.map((item) {
                    final cat = provider.categoryById(item.categoryId);
                    final color = Color(cat.color);
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DaeriCard(
                        onTap: () =>
                            AddExpenseSheet.show(context, existing: item),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 12,
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: color.withAlpha(65),
                                shape: BoxShape.circle,
                              ),
                              child: Icon(
                                cat.iconData,
                                size: 18,
                                color: context.daeriColors.textPrimary,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.title,
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    cat.name +
                                        (item.note != null &&
                                                item.note!.isNotEmpty
                                            ? ' · ${item.note}'
                                            : ''),
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              formatRupiah(item.amount),
                              style: AppTextStyles.labelLarge.copyWith(
                                fontWeight: FontWeight.w800,
                                color: AppColors.roseDark,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              );
            }),
        ],
      ),
    );
  }
}
