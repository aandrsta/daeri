import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/models/models.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class MediaWrappedSheet extends StatefulWidget {
  const MediaWrappedSheet({super.key, required this.items});

  final List<MediaEntry> items;

  static Future<void> show(BuildContext context, List<MediaEntry> items) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useRootNavigator: true,
      backgroundColor: Theme.of(context).cardTheme.color ?? AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => MediaWrappedSheet(items: items),
    );
  }

  @override
  State<MediaWrappedSheet> createState() => _MediaWrappedSheetState();
}

class _MediaWrappedSheetState extends State<MediaWrappedSheet> {
  late int _selectedYear;

  List<int> get _availableYears {
    final years = <int>{DateTime.now().year};
    for (final m in widget.items) {
      years.add((m.finishedAt ?? m.updatedAt).year);
    }
    return years.toList()..sort((a, b) => b.compareTo(a));
  }

  @override
  void initState() {
    super.initState();
    _selectedYear = DateTime.now().year;
  }

  @override
  Widget build(BuildContext context) {
    final years = _availableYears;
    final yearItems = widget.items
        .where((m) => (m.finishedAt ?? m.updatedAt).year == _selectedYear)
        .toList();

    final completed = yearItems.where((m) => m.status == 'completed').toList();
    final watchesCount = yearItems
        .where((m) => m.type == 'anime' || m.type == 'film')
        .length;
    final readsCount = yearItems
        .where((m) => m.type == 'manga' || m.type == 'book')
        .length;

    final rated = yearItems.where((m) => m.rating != null).toList();
    final avgRating = rated.isEmpty
        ? null
        : rated.fold<double>(0, (s, m) => s + m.rating!) / rated.length;

    final totalProgress = yearItems.fold<int>(0, (s, m) => s + m.progress);
    final totalRewatches =
        yearItems.fold<int>(0, (s, m) => s + m.rewatchCount);

    final tagCounts = <String, int>{};
    for (final m in yearItems) {
      for (final t in m.tags) {
        final key = t.trim().toLowerCase();
        if (key.isNotEmpty) {
          tagCounts[key] = (tagCounts[key] ?? 0) + 1;
        }
      }
    }
    final topTags = (tagCounts.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .toList();

    final topRated = [...rated]
      ..sort((a, b) => (b.rating ?? 0).compareTo(a.rating ?? 0));

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.5,
      maxChildSize: 0.92,
      expand: false,
      builder: (_, ctrl) => ListView(
        controller: ctrl,
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
        children: [
          Center(
            child: Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: context.daeriColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'media wrapped',
                      style: AppTextStyles.titleLarge.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      'your yearly watch & read recap',
                      style: AppTextStyles.caption,
                    ),
                  ],
                ),
              ),
              DropdownButton<int>(
                value: _selectedYear,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(14),
                items: years
                    .map(
                      (y) => DropdownMenuItem(
                        value: y,
                        child: Text(
                          '$y',
                          style: AppTextStyles.labelLarge.copyWith(
                            color: AppColors.roseDark,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (v) {
                  if (v != null) setState(() => _selectedYear = v);
                },
              ),
            ],
          ),
          const SizedBox(height: 16),

          if (yearItems.isEmpty)
            const DaeriEmptyState(
              emoji: '🎬',
              title: 'no media logged this year',
              subtitle: 'add anime, films, manga, or books to build your wrapped',
            )
          else ...[
            // Hero stat grid (2x2)
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: context.adaptiveAspectRatio(1.65),
              children: [
                _WrappedStatCard(
                  label: 'total logged',
                  value: '${yearItems.length}',
                  sub: '${completed.length} completed',
                  color: AppColors.dustyRose.withAlpha(85),
                ),
                _WrappedStatCard(
                  label: 'avg rating',
                  value: avgRating != null
                      ? '${avgRating.toStringAsFixed(1)} / 5'
                      : '-',
                  sub: '${rated.length} rated',
                  color: AppColors.study.withAlpha(110),
                ),
                _WrappedStatCard(
                  label: 'watchs vs reads',
                  value: '$watchesCount · $readsCount',
                  sub: 'episodes/ch: $totalProgress',
                  color: AppColors.sky.withAlpha(95),
                ),
                _WrappedStatCard(
                  label: 'rewatches',
                  value: '$totalRewatches',
                  sub: 'comfort favorites',
                  color: AppColors.lavender.withAlpha(95),
                ),
              ],
            ),
            const SizedBox(height: 16),

            if (topTags.isNotEmpty) ...[
              Text('favorite tags & genres', style: AppTextStyles.titleMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: topTags
                    .map(
                      (e) => DaeriChip(
                        label: '#${e.key} (${e.value})',
                        color: AppColors.sage.withAlpha(90),
                        textColor: AppColors.sageDark,
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 16),
            ],

            if (topRated.isNotEmpty) ...[
              Text('top rated in $_selectedYear',
                  style: AppTextStyles.titleMedium),
              const SizedBox(height: 8),
              ...topRated.take(5).map(
                    (m) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: DaeriCard(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    m.title.toLowerCase(),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: AppTextStyles.labelLarge,
                                  ),
                                  Text(
                                    '${m.type} · ${m.status.replaceAll('_', ' ')}',
                                    style: AppTextStyles.caption,
                                  ),
                                ],
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                const Icon(
                                  CupertinoIcons.star_fill,
                                  size: 14,
                                  color: AppColors.starGold,
                                ),
                                const SizedBox(width: 4),
                                Text(
                                  m.rating!.toStringAsFixed(1),
                                  style: AppTextStyles.labelLarge.copyWith(
                                    color: AppColors.starGoldDark,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
            ],
          ],
        ],
      ),
    );
  }
}

class _WrappedStatCard extends StatelessWidget {
  const _WrappedStatCard({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
  });

  final String label;
  final String value;
  final String sub;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: AppTextStyles.caption.copyWith(
              color: context.daeriColors.textSecondary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            value,
            style: AppTextStyles.titleLarge.copyWith(
              fontWeight: FontWeight.w800,
              color: context.daeriColors.textPrimary,
            ),
          ),
          Text(
            sub,
            style: AppTextStyles.caption.copyWith(
              fontSize: 11,
              color: context.daeriColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}
