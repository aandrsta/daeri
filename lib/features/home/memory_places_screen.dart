import 'dart:io';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

/// Zero-dependency stylized travel pinboard + relative coordinate map canvas
/// built from all locations attached to Daets & Replies.
class MemoryPlacesScreen extends StatefulWidget {
  const MemoryPlacesScreen({super.key});

  @override
  State<MemoryPlacesScreen> createState() => _MemoryPlacesScreenState();
}

class _MemoryPlacesScreenState extends State<MemoryPlacesScreen> {
  String? _selectedKey;

  void _openPlaceSheet(BuildContext context, PlaceMemoryGroup group) {
    setState(() => _selectedKey = group.key);
    final validPhotos = group.photoPaths
        .where((p) => p.isNotEmpty && File(p).existsSync())
        .toList(growable: false);

    showDaeriBottomSheet<void>(
      context,
      builder: (ctx) {
        final c = ctx.daeriColors;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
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
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: AppColors.dustyRose.withAlpha(
                            c.isDark ? 65 : 95,
                          ),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          CupertinoIcons.placemark_fill,
                          size: 17,
                          color: c.roseText,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              group.location.name.toLowerCase(),
                              style: AppTextStyles.titleLarge.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            if (group.location.address != null &&
                                group.location.address!.isNotEmpty)
                              Text(
                                group.location.address!.toLowerCase(),
                                style: AppTextStyles.caption,
                              ),
                          ],
                        ),
                      ),
                      DaeriChip(
                        label:
                            '${group.memoryCount} ${group.memoryCount == 1 ? 'memory' : 'memories'}',
                      ),
                    ],
                  ),
                  if (validPhotos.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 112,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        itemCount: validPhotos.length,
                        separatorBuilder: (_, _) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) => GestureDetector(
                          onTap: () => FullscreenImageViewer.show(
                            ctx,
                            imagePaths: validPhotos,
                            initialIndex: idx,
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(14),
                            child: Image.file(
                              File(validPhotos[idx]),
                              width: 112,
                              height: 112,
                              fit: BoxFit.cover,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  ...group.items.map((item) {
                    final dateLabel = DateFormat('EEE, d MMM yyyy · HH:mm')
                        .format(item.createdAt)
                        .toLowerCase();
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          Navigator.pop(ctx);
                          context.push('/tweet/${item.parentEntryId}');
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: c.surfaceAlt,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: c.divider),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  if (item.isReply) ...[
                                    DaeriChip(
                                      label: 'reply',
                                      color: AppColors.lavender.withAlpha(
                                        c.isDark ? 65 : 110,
                                      ),
                                      textColor: c.textPrimary,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Expanded(
                                    child: Text(
                                      dateLabel,
                                      style: AppTextStyles.caption,
                                    ),
                                  ),
                                  if (item.weatherId != null &&
                                      item.weatherId!.isNotEmpty)
                                    WeatherStampBadge(
                                      weatherId: item.weatherId!,
                                    ),
                                ],
                              ),
                              const SizedBox(height: 6),
                              Text(
                                item.body.isEmpty
                                    ? '(media memory)'
                                    : item.body,
                                style: AppTextStyles.bodyMedium,
                                maxLines: 3,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();
    final places = journal.placeMemoryGroups;
    final c = context.daeriColors;

    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(CupertinoIcons.back),
          onPressed: () => context.pop(),
        ),
        title: Text('memory places (${places.length})'),
      ),
      body: places.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: DaeriEmptyState(
                  emoji: '📍',
                  title: 'no places pinned yet',
                  subtitle: 'add a location when writing a daets or reply to build your personal travel pinboard.',
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 36),
              children: [
                // Stylized Travel Pin Canvas
                _TravelPinCanvas(
                  places: places,
                  selectedKey: _selectedKey,
                  onSelect: (g) => _openPlaceSheet(context, g),
                ),
                const SizedBox(height: 16),
                Text(
                  'visited spots (${places.length})',
                  style: AppTextStyles.labelLarge.copyWith(
                    color: c.textSecondary,
                  ),
                ),
                const SizedBox(height: 10),
                GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: context.adaptiveAspectRatio(0.92),
                  ),
                  itemCount: places.length,
                  itemBuilder: (ctx, i) {
                    final group = places[i];
                    final cover = group.photoPaths
                        .where((p) => p.isNotEmpty && File(p).existsSync())
                        .firstOrNull;
                    final accent = AppColors
                        .pastelSwatches[i % AppColors.pastelSwatches.length];

                    return InkWell(
                      borderRadius: BorderRadius.circular(18),
                      onTap: () => _openPlaceSheet(context, group),
                      child: Container(
                        decoration: BoxDecoration(
                          color: c.cardBg,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: _selectedKey == group.key
                                ? AppColors.roseDark
                                : c.divider,
                            width: _selectedKey == group.key ? 1.5 : 1,
                          ),
                        ),
                        clipBehavior: Clip.antiAlias,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: cover != null
                                  ? Image.file(
                                      File(cover),
                                      width: double.infinity,
                                      fit: BoxFit.cover,
                                    )
                                  : Container(
                                      width: double.infinity,
                                      color: accent.withAlpha(
                                        c.isDark ? 45 : 75,
                                      ),
                                      alignment: Alignment.center,
                                      child: Icon(
                                        CupertinoIcons.placemark_fill,
                                        size: 32,
                                        color: c.textPrimary.withAlpha(155),
                                      ),
                                    ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(10),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    group.location.name.toLowerCase(),
                                    style: AppTextStyles.labelLarge.copyWith(
                                      fontWeight: FontWeight.w800,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${group.memoryCount} ${group.memoryCount == 1 ? 'memory' : 'memories'} · ${DateFormat('d MMM').format(group.lastVisitedAt).toLowerCase()}',
                                    style: AppTextStyles.caption,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ],
            ),
    );
  }
}

class _TravelPinCanvas extends StatelessWidget {
  const _TravelPinCanvas({
    required this.places,
    required this.selectedKey,
    required this.onSelect,
  });

  final List<PlaceMemoryGroup> places;
  final String? selectedKey;
  final ValueChanged<PlaceMemoryGroup> onSelect;

  /// Computes normalized `(x, y)` in `[0.12..0.88]` for each place using real
  /// lat/lng when available or a deterministic cozy constellation fallback.
  List<Offset> _computePinPositions() {
    final withCoords = places.where((p) => p.location.hasCoordinates).toList();
    double minLat = 0, maxLat = 0, minLng = 0, maxLng = 0;
    if (withCoords.isNotEmpty) {
      minLat = withCoords.map((p) => p.location.lat!).reduce(math.min);
      maxLat = withCoords.map((p) => p.location.lat!).reduce(math.max);
      minLng = withCoords.map((p) => p.location.lng!).reduce(math.min);
      maxLng = withCoords.map((p) => p.location.lng!).reduce(math.max);
    }
    final latSpan = (maxLat - minLat).abs();
    final lngSpan = (maxLng - minLng).abs();

    final out = <Offset>[];
    for (var i = 0; i < places.length; i++) {
      final p = places[i];
      if (p.location.hasCoordinates && (latSpan > 0.0005 || lngSpan > 0.0005)) {
        final nx = lngSpan > 0.0005
            ? ((p.location.lng! - minLng) / lngSpan)
            : 0.5;
        final ny = latSpan > 0.0005
            ? (1.0 - ((p.location.lat! - minLat) / latSpan))
            : 0.5;
        out.add(Offset(0.14 + nx * 0.72, 0.18 + ny * 0.64));
      } else {
        // Golden-angle spiral distribution so pins never overlap awkwardly
        final angle = i * 2.39996;
        final radius = places.length == 1
            ? 0.0
            : (0.14 + 0.24 * math.sqrt((i + 1) / places.length));
        final x = (0.5 + math.cos(angle) * radius).clamp(0.14, 0.86);
        final y = (0.5 + math.sin(angle) * radius * 0.85).clamp(0.18, 0.82);
        out.add(Offset(x, y));
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final visible = places.take(12).toList(growable: false);
    final coords = _computePinPositions().take(visible.length).toList();

    return Container(
      height: 210,
      decoration: BoxDecoration(
        color: c.isDark ? AppColors.pinboardDarkBg : AppColors.pinboardLightBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: c.divider, width: 1.2),
      ),
      clipBehavior: Clip.antiAlias,
      child: LayoutBuilder(
        builder: (ctx, box) {
          final pts = coords
              .map((n) => Offset(n.dx * box.maxWidth, n.dy * box.maxHeight))
              .toList(growable: false);

          return Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _PinMapPainter(points: pts, isDark: c.isDark),
                ),
              ),
              Positioned(
                left: 12,
                top: 10,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: c.cardBg.withAlpha(215),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'travel pinboard · tap a pin',
                    style: AppTextStyles.caption.copyWith(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w700,
                      color: c.textSecondary,
                    ),
                  ),
                ),
              ),
              for (var i = 0; i < visible.length; i++)
                Positioned(
                  left: (pts[i].dx - 16).clamp(6.0, box.maxWidth - 38),
                  top: (pts[i].dy - 26).clamp(28.0, box.maxHeight - 36),
                  child: GestureDetector(
                    onTap: () => onSelect(visible[i]),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 3,
                          ),
                          decoration: BoxDecoration(
                            color: selectedKey == visible[i].key
                                ? AppColors.roseDark
                                : c.cardBg.withAlpha(235),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: AppColors.roseDark.withAlpha(170),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withAlpha(22),
                                blurRadius: 6,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.placemark_fill,
                                size: 11,
                                color: selectedKey == visible[i].key
                                    ? Colors.white
                                    : AppColors.roseDark,
                              ),
                              const SizedBox(width: 3),
                              ConstrainedBox(
                                constraints: const BoxConstraints(maxWidth: 74),
                                child: Text(
                                  visible[i].location.name.toLowerCase(),
                                  style: AppTextStyles.caption.copyWith(
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w800,
                                    color: selectedKey == visible[i].key
                                        ? Colors.white
                                        : c.textPrimary,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _PinMapPainter extends CustomPainter {
  const _PinMapPainter({required this.points, required this.isDark});

  final List<Offset> points;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    // Dot-grid cartography texture
    final dotPaint = Paint()
      ..color = (isDark ? AppColors.lavender : AppColors.roseDark).withAlpha(
        isDark ? 35 : 42,
      );
    for (double x = 14; x < size.width; x += 20) {
      for (double y = 14; y < size.height; y += 20) {
        canvas.drawCircle(Offset(x, y), 1.1, dotPaint);
      }
    }

    // Soft pastel contour arcs
    final contour = Paint()
      ..color = AppColors.sageDark.withAlpha(isDark ? 32 : 42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.22, size.height * 0.72),
        width: size.width * 0.65,
        height: size.height * 0.75,
      ),
      contour,
    );
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.width * 0.82, size.height * 0.28),
        width: size.width * 0.55,
        height: size.height * 0.65,
      ),
      contour,
    );

    // Dotted travel path connecting pins
    if (points.length >= 2) {
      final trailPaint = Paint()
        ..color = AppColors.roseDark.withAlpha(isDark ? 120 : 145)
        ..strokeWidth = 1.4
        ..strokeCap = StrokeCap.round;
      for (var i = 0; i < points.length - 1; i++) {
        final a = points[i];
        final b = points[i + 1];
        final dist = (b - a).distance;
        const dash = 5.0;
        final steps = (dist / (dash * 2)).floor();
        for (var s = 0; s < steps; s++) {
          final t1 = (s * 2 * dash) / dist;
          final t2 = ((s * 2 + 1) * dash) / dist;
          canvas.drawLine(
            Offset.lerp(a, b, t1)!,
            Offset.lerp(a, b, t2.clamp(0.0, 1.0))!,
            trailPaint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _PinMapPainter oldDelegate) =>
      oldDelegate.points != points || oldDelegate.isDark != isDark;
}
