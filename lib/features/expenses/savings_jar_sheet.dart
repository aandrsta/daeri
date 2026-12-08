import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/number_formatter.dart';
import '../../core/widgets/widgets.dart';

/// Visual Savings Goals & Wishlist Jar card inside ExpenseScreen.
class SavingsJarsSection extends StatelessWidget {
  const SavingsJarsSection({super.key});

  Future<void> _openCreateJar(BuildContext context) async {
    final titleCtrl = TextEditingController();
    final targetCtrl = TextEditingController();
    var selectedColor = AppColors.pastelSwatches.first.toARGB32();

    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheetState) {
          final c = ctx.daeriColors;
          return Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              8,
              20,
              MediaQuery.of(ctx).viewInsets.bottom + 24,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Center(child: DaeriSheetHandle()),
                  const SizedBox(height: 12),
                  Text(
                    'new wishlist jar',
                    style: AppTextStyles.titleLarge.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: titleCtrl,
                    decoration: const InputDecoration(
                      labelText: 'goal name (e.g. concert, camera, trip)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: targetCtrl,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      ThousandsSeparatorInputFormatter(),
                    ],
                    decoration: const InputDecoration(
                      labelText: 'target amount (rp)',
                      prefixText: 'rp ',
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'pastel jar color',
                    style: AppTextStyles.labelLarge.copyWith(
                      color: c.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 10,
                    runSpacing: 8,
                    children: AppColors.pastelSwatches.map((swatch) {
                      final val = swatch.toARGB32();
                      final selected = val == selectedColor;
                      return GestureDetector(
                        onTap: () => setSheetState(() => selectedColor = val),
                        child: Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(
                            color: swatch,
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: selected
                                  ? c.textPrimary
                                  : Colors.transparent,
                              width: 2.2,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () async {
                        final raw = targetCtrl.text.replaceAll(
                          RegExp(r'[^0-9]'),
                          '',
                        );
                        final target = int.tryParse(raw) ?? 0;
                        if (titleCtrl.text.trim().isEmpty || target <= 0) {
                          return;
                        }
                        await ctx.read<ExpenseProvider>().createSavingsJar(
                              title: titleCtrl.text.trim(),
                              targetAmount: target,
                              color: selectedColor,
                            );
                        if (ctx.mounted) {
                          Navigator.pop(ctx);
                          DaeriToast.show(ctx, message: 'wishlist jar created');
                        }
                      },
                      child: const Text('create jar'),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
    titleCtrl.dispose();
    targetCtrl.dispose();
  }

  Future<void> _openTopUp(BuildContext context, SavingsJar jar) async {
    final amountCtrl = TextEditingController();
    final noteCtrl = TextEditingController();

    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) => Padding(
        padding: EdgeInsets.fromLTRB(
          20,
          8,
          20,
          MediaQuery.of(ctx).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Text(
                'top up "${jar.title}"',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${formatRupiah(jar.savedAmount)} / ${formatRupiah(jar.targetAmount)} (${jar.progressPercent}%)',
                style: AppTextStyles.caption,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: amountCtrl,
                autofocus: true,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  ThousandsSeparatorInputFormatter(),
                ],
                decoration: const InputDecoration(
                  labelText: 'deposit amount (rp)',
                  prefixText: 'rp ',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: noteCtrl,
                decoration: const InputDecoration(
                  labelText: 'note (optional)',
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () async {
                    final raw = amountCtrl.text.replaceAll(
                      RegExp(r'[^0-9]'),
                      '',
                    );
                    final amount = int.tryParse(raw) ?? 0;
                    if (amount <= 0) return;
                    await ctx.read<ExpenseProvider>().addDepositToJar(
                          jarId: jar.id,
                          amount: amount,
                          note: noteCtrl.text,
                        );
                    if (ctx.mounted) {
                      Navigator.pop(ctx);
                      DaeriToast.show(
                        ctx,
                        message:
                            'saved +${formatRupiah(amount)} to "${jar.title}"',
                      );
                    }
                  },
                  child: const Text('save deposit'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    amountCtrl.dispose();
    noteCtrl.dispose();
  }

  Future<void> _openJarHistory(BuildContext context, SavingsJar jar) async {
    await showDaeriBottomSheet<void>(
      context,
      builder: (ctx) {
        final provider = ctx.watch<ExpenseProvider>();
        final liveJar = provider.savingsJars
            .where((j) => j.id == jar.id)
            .firstOrNull;
        if (liveJar == null) return const SizedBox.shrink();
        final deposits = provider.depositsForJar(liveJar.id);
        final c = ctx.daeriColors;
        final jarColor = Color(liveJar.color);

        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Center(child: DaeriSheetHandle()),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Container(
                      width: 14,
                      height: 14,
                      decoration: BoxDecoration(
                        color: jarColor,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        liveJar.title,
                        style: AppTextStyles.titleLarge.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      icon: Icon(
                        CupertinoIcons.trash,
                        size: 18,
                        color: c.textHint,
                      ),
                      onPressed: () async {
                        final ok = await showDaeriConfirmDialog(
                          ctx,
                          title: 'delete "${liveJar.title}"?',
                          message:
                              'this removes the jar and its deposit history.',
                          confirmLabel: 'delete',
                        );
                        if (ok && ctx.mounted) {
                          await provider.deleteSavingsJar(liveJar.id);
                          if (ctx.mounted) Navigator.pop(ctx);
                        }
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  '${formatRupiah(liveJar.savedAmount)} of ${formatRupiah(liveJar.targetAmount)} (${liveJar.progressPercent}%)',
                  style: AppTextStyles.bodyMedium.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: liveJar.progress,
                    minHeight: 10,
                    backgroundColor: c.surfaceAlt,
                    valueColor: AlwaysStoppedAnimation(jarColor),
                  ),
                ),
                const SizedBox(height: 14),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      _openTopUp(context, liveJar);
                    },
                    icon: const Icon(CupertinoIcons.add, size: 16),
                    label: const Text('+ top up'),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'deposit history (${deposits.length})',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                if (deposits.isEmpty)
                  Text(
                    'no deposits yet — tap "+ top up" to start filling your jar',
                    style: AppTextStyles.caption,
                  )
                else
                  ...deposits.map((dep) {
                    final dateLabel = DateFormat(
                      'd MMM yyyy · HH:mm',
                    ).format(dep.createdAt).toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  dep.note ?? 'top up deposit',
                                  style: AppTextStyles.bodyMedium.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(dateLabel, style: AppTextStyles.caption),
                              ],
                            ),
                          ),
                          Text(
                            '+${formatRupiah(dep.amount)}',
                            style: AppTextStyles.labelLarge.copyWith(
                              color: c.sageText,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<ExpenseProvider>();
    final jars = provider.savingsJars;
    final c = context.daeriColors;

    return DaeriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                CupertinoIcons.sparkles,
                size: 16,
                color: AppColors.roseDark,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'wishlist jars',
                  style: AppTextStyles.labelLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => _openCreateJar(context),
                child: Text(
                  '+ new jar',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.roseText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (jars.isEmpty) ...[
            const SizedBox(height: 6),
            Text(
              'create a pastel savings jar for concerts, cameras, trips, or emergency funds',
              style: AppTextStyles.caption,
            ),
          ] else ...[
            const SizedBox(height: 10),
            ...jars.map((jar) {
              final jarColor = Color(jar.color);
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: () => _openJarHistory(context, jar),
                  child: Container(
                    padding: const EdgeInsets.all(11),
                    decoration: BoxDecoration(
                      color: jarColor.withAlpha(c.isDark ? 35 : 48),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: jarColor.withAlpha(c.isDark ? 120 : 160),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                jar.title,
                                style: AppTextStyles.labelLarge.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (jar.isCompleted)
                              DaeriChip(
                                label: 'goal reached',
                                color: AppColors.sage.withAlpha(110),
                                textColor: c.sageText,
                              )
                            else
                              GestureDetector(
                                onTap: () => _openTopUp(context, jar),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.roseDark,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    '+ top up',
                                    style: AppTextStyles.labelSmall.copyWith(
                                      color: Colors.white,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: LinearProgressIndicator(
                            value: jar.progress,
                            minHeight: 8,
                            backgroundColor: c.cardBg.withAlpha(200),
                            valueColor: AlwaysStoppedAnimation(
                              jar.isCompleted ? AppColors.sageDark : jarColor,
                            ),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              '${formatRupiah(jar.savedAmount)} / ${formatRupiah(jar.targetAmount)}',
                              style: AppTextStyles.caption.copyWith(
                                color: c.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            Text(
                              '${jar.progressPercent}%',
                              style: AppTextStyles.caption.copyWith(
                                color: c.textSecondary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
