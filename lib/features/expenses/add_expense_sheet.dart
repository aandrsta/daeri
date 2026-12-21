import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/widgets.dart';

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key, this.existing});

  final ExpenseModel? existing;

  static Future<void> show(BuildContext context, {ExpenseModel? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) => AddExpenseSheet(existing: existing),
    );
  }

  @override
  State<AddExpenseSheet> createState() => _AddExpenseSheetState();
}

class _AddExpenseSheetState extends State<AddExpenseSheet> {
  late final TextEditingController _amountCtrl;
  late final TextEditingController _titleCtrl;
  late final TextEditingController _noteCtrl;
  final TextEditingController _customCatCtrl = TextEditingController();
  late String _categoryId;
  late DateTime _spentAt;
  bool _saveAsTemplate = false;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amountCtrl = TextEditingController(
      text: e != null ? formatThousands(e.amount) : '',
    );
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId ?? kDefaultExpenseCategories.first.id;
    _spentAt = e?.spentAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    _customCatCtrl.dispose();
    super.dispose();
  }

  Future<void> _addCustomCategory() async {
    final raw = _customCatCtrl.text.trim();
    if (raw.isEmpty) return;
    final provider = context.read<ExpenseProvider>();
    final existedBefore = provider.categories.any(
      (c) => c.name.toLowerCase() == raw.toLowerCase(),
    );
    final cat = await provider.addCategory(raw);
    if (cat == null || !mounted) return;
    setState(() {
      _categoryId = cat.id;
      _customCatCtrl.clear();
    });
    DaeriToast.show(
      context,
      message: existedBefore
          ? 'selected "${cat.name}"'
          : 'category "${cat.name}" saved',
    );
  }

  Future<void> _deleteCustomCategory(ExpenseCategory cat) async {
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete "${cat.name}"?',
      message: 'expenses in this category will move to "other".',
      confirmLabel: 'delete',
    );
    if (!ok || !mounted) return;
    final deleted = await context.read<ExpenseProvider>().deleteCategory(
      cat.id,
    );
    if (deleted && mounted) {
      if (_categoryId == cat.id) {
        setState(() => _categoryId = kDefaultExpenseCategories.first.id);
      }
      DaeriToast.show(
        context,
        message: 'category removed',
        type: DaeriToastType.info,
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _spentAt,
      firstDate: DateTime(2020),
      lastDate: DateTime.now().add(const Duration(days: 1)),
    );
    if (picked != null && mounted) {
      setState(() {
        _spentAt = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _spentAt.hour,
          _spentAt.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    final rawDigits = _amountCtrl.text.replaceAll(RegExp(r'[^0-9]'), '');
    final amount = int.tryParse(rawDigits) ?? 0;
    final title = _titleCtrl.text.trim();
    if (amount <= 0) {
      DaeriToast.show(
        context,
        message: 'enter a valid amount',
        type: DaeriToastType.info,
      );
      return;
    }
    if (title.isEmpty) {
      DaeriToast.show(
        context,
        message: 'enter an expense title',
        type: DaeriToastType.info,
      );
      return;
    }

    final provider = context.read<ExpenseProvider>();
    if (_isEditing) {
      await provider.updateExpense(
        widget.existing!.copyWith(
          amount: amount,
          title: title.toLowerCase(),
          categoryId: _categoryId,
          note: _noteCtrl.text.trim(),
          clearNote: _noteCtrl.text.trim().isEmpty,
          spentAt: _spentAt,
        ),
      );
      if (mounted) {
        Navigator.pop(context);
        DaeriToast.show(context, message: 'expense updated');
      }
    } else {
      await provider.addExpense(
        amount: amount,
        title: title,
        categoryId: _categoryId,
        note: _noteCtrl.text.trim(),
        spentAt: _spentAt,
      );
      if (_saveAsTemplate) {
        await provider.addTemplate(
          title: title,
          amount: amount,
          categoryId: _categoryId,
        );
      }
      if (mounted) {
        await trackBounty(context, BountyType.logExpense);
        if (!mounted) return;
        Navigator.pop(context);
        DaeriToast.show(
          context,
          message: _saveAsTemplate
              ? 'expense logged & template saved'
              : 'expense logged',
        );
      }
    }
  }

  Future<void> _delete() async {
    final e = widget.existing;
    if (e == null) return;
    final ok = await showDaeriConfirmDialog(
      context,
      title: 'delete expense?',
      message: 'remove "${e.title}" (${formatRupiah(e.amount)})?',
    );
    if (!ok || !mounted) return;
    await context.read<ExpenseProvider>().deleteExpense(e.id);
    if (mounted) {
      Navigator.pop(context);
      DaeriToast.show(
        context,
        message: 'expense deleted',
        type: DaeriToastType.info,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final categories = provider.categories;
    final templates = provider.templates;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(20, 14, 20, bottomInset + 22),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: context.daeriColors.divider,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    _isEditing ? 'edit expense' : 'new expense',
                    style: AppTextStyles.titleLarge,
                  ),
                ),
                if (_isEditing)
                  IconButton(
                    onPressed: _delete,
                    icon: const Icon(
                      Icons.delete_outline_rounded,
                      color: AppColors.error,
                      size: 20,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            if (!_isEditing && templates.isNotEmpty) ...[
              Text('quick templates', style: AppTextStyles.labelSmall),
              const SizedBox(height: 6),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: templates.map((tpl) {
                    final c = context.daeriColors;
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: GestureDetector(
                        onTap: () {
                          setState(() {
                            _amountCtrl.text = formatThousands(tpl.amount);
                            _titleCtrl.text = tpl.title;
                            _categoryId = tpl.categoryId;
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.lavender.withAlpha(
                              c.isDark ? 45 : 70,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: AppColors.lavenderDark.withAlpha(140),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                '${tpl.title} · ${formatThousands(tpl.amount)}',
                                style: AppTextStyles.labelSmall.copyWith(
                                  color: c.textPrimary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(width: 5),
                              GestureDetector(
                                onTap: () => provider.deleteTemplate(tpl.id),
                                child: Icon(
                                  Icons.close_rounded,
                                  size: 13,
                                  color: c.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 12),
            ],
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              inputFormatters: const [ThousandsSeparatorInputFormatter()],
              autofocus: !_isEditing,
              decoration: const InputDecoration(
                prefixText: 'rp ',
                hintText: '25.000',
                labelText: 'amount',
              ),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _titleCtrl,
              decoration: const InputDecoration(
                hintText: 'iced matcha latte, grab, groceries...',
                labelText: 'what did you spend on?',
              ),
            ),
            const SizedBox(height: 14),
            Text('category', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: categories.map((cat) {
                final selected = cat.id == _categoryId;
                final color = Color(cat.color);
                final c = context.daeriColors;
                final isCustom = !kDefaultExpenseCategoryIds.contains(cat.id);
                return GestureDetector(
                  onTap: () => setState(() => _categoryId = cat.id),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 11,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? color.withAlpha(115) : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? color : c.divider,
                        width: selected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(cat.iconData, size: 14, color: c.textPrimary),
                        const SizedBox(width: 6),
                        Text(
                          cat.name,
                          style: AppTextStyles.labelSmall.copyWith(
                            color: c.textPrimary,
                            fontWeight: selected
                                ? FontWeight.w800
                                : FontWeight.w600,
                          ),
                        ),
                        if (isCustom) ...[
                          const SizedBox(width: 5),
                          GestureDetector(
                            onTap: () => _deleteCustomCategory(cat),
                            child: Icon(
                              Icons.close_rounded,
                              size: 14,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _customCatCtrl,
                    onSubmitted: (_) => _addCustomCategory(),
                    decoration: const InputDecoration(
                      hintText: 'add custom category...',
                      isDense: true,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ElevatedButton(
                  onPressed: _addCustomCategory,
                  style: ElevatedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  child: const Text('add'),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                GestureDetector(
                  onTap: _pickDate,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: context.daeriColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: context.daeriColors.divider),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          CupertinoIcons.calendar,
                          size: 15,
                          color: AppColors.roseDark,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          DateFormat('MMM d, yyyy')
                              .format(_spentAt)
                              .toLowerCase(),
                          style: AppTextStyles.labelSmall.copyWith(
                            color: context.daeriColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _noteCtrl,
              decoration: const InputDecoration(
                hintText: 'optional note...',
                labelText: 'note',
              ),
            ),
            if (!_isEditing) ...[
              const SizedBox(height: 10),
              GestureDetector(
                onTap: () => setState(() => _saveAsTemplate = !_saveAsTemplate),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _saveAsTemplate
                          ? CupertinoIcons.checkmark_square_fill
                          : CupertinoIcons.square,
                      size: 18,
                      color: _saveAsTemplate
                          ? AppColors.roseDark
                          : context.daeriColors.textHint,
                    ),
                    const SizedBox(width: 7),
                    Text(
                      'save as 1-tap quick template',
                      style: AppTextStyles.labelSmall.copyWith(
                        color: context.daeriColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 16),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.roseDark,
                  foregroundColor: Colors.white,
                  shape: const StadiumBorder(),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: Text(_isEditing ? 'save changes' : 'save expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
