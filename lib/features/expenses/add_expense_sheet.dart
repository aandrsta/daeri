import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/achievement_hooks.dart';
import '../../core/widgets/widgets.dart';

class AddExpenseSheet extends StatefulWidget {
  const AddExpenseSheet({super.key, this.existing});

  final ExpenseModel? existing;

  static Future<void> show(BuildContext context, {ExpenseModel? existing}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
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
  late String _categoryId;
  late String _paymentMethod;
  late DateTime _spentAt;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final e = widget.existing;
    _amountCtrl = TextEditingController(
      text: e != null ? e.amount.toString() : '',
    );
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _noteCtrl = TextEditingController(text: e?.note ?? '');
    _categoryId = e?.categoryId ?? kDefaultExpenseCategories.first.id;
    _paymentMethod = e?.paymentMethod ?? kExpensePaymentMethods.first;
    _spentAt = e?.spentAt ?? DateTime.now();
  }

  @override
  void dispose() {
    _amountCtrl.dispose();
    _titleCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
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
          paymentMethod: _paymentMethod,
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
        paymentMethod: _paymentMethod,
        note: _noteCtrl.text.trim(),
        spentAt: _spentAt,
      );
      if (mounted) {
        await trackBounty(context, BountyType.logExpense);
        if (!mounted) return;
        Navigator.pop(context);
        DaeriToast.show(context, message: 'expense logged');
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
    final categories = context.watch<ExpenseProvider>().categories;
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
                      CupertinoIcons.trash,
                      color: AppColors.error,
                      size: 20,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              autofocus: !_isEditing,
              decoration: const InputDecoration(
                prefixText: 'rp ',
                hintText: '25000',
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
                            fontWeight:
                                selected ? FontWeight.w800 : FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 14),
            Text('payment method', style: AppTextStyles.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: kExpensePaymentMethods.map((m) {
                final selected = m == _paymentMethod;
                final c = context.daeriColors;
                return GestureDetector(
                  onTap: () => setState(() => _paymentMethod = m),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: selected ? AppColors.lavenderDark : c.surfaceAlt,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: selected ? AppColors.lavenderDark : c.divider,
                      ),
                    ),
                    child: Text(
                      m,
                      style: AppTextStyles.labelSmall.copyWith(
                        color: selected ? Colors.white : c.textSecondary,
                      ),
                    ),
                  ),
                );
              }).toList(),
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
