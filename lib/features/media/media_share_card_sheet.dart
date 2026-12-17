import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/utils/card_capture_helper.dart';
import '../../core/widgets/widgets.dart';
import 'media_review_widgets.dart';

enum MediaShareCardKind { cinemaTicket, libraryCard }

/// Generates a retro Cinema Ticket (for watchs) or Vintage Library Card (for reads)
/// as a local PNG via RepaintBoundary.
class MediaShareCardSheet extends StatefulWidget {
  const MediaShareCardSheet({
    super.key,
    required this.title,
    required this.mediaType,
    this.coverUrl,
    this.rating = 0,
    this.review = '',
    this.status = 'completed',
    this.dateLabel,
    this.isRewatch = false,
    this.rewatchCount = 0,
    this.creator,
  });

  final String title;
  final String mediaType;
  final String? coverUrl;
  final double rating;
  final String review;
  final String status;
  final String? dateLabel;
  final bool isRewatch;
  final int rewatchCount;
  final String? creator;

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String mediaType,
    String? coverUrl,
    double rating = 0,
    String review = '',
    String status = 'completed',
    String? dateLabel,
    bool isRewatch = false,
    int rewatchCount = 0,
    String? creator,
  }) {
    return showDaeriBottomSheet<void>(
      context,
      builder: (_) => MediaShareCardSheet(
        title: title,
        mediaType: mediaType,
        coverUrl: coverUrl,
        rating: rating,
        review: review,
        status: status,
        dateLabel: dateLabel,
        isRewatch: isRewatch,
        rewatchCount: rewatchCount,
        creator: creator,
      ),
    );
  }

  @override
  State<MediaShareCardSheet> createState() => _MediaShareCardSheetState();
}

class _MediaShareCardSheetState extends State<MediaShareCardSheet> {
  final _repaintKey = GlobalKey();
  late MediaShareCardKind _kind;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _kind = isScreenMediaType(widget.mediaType)
        ? MediaShareCardKind.cinemaTicket
        : MediaShareCardKind.libraryCard;
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.saveToGallery(
      context,
      _repaintKey,
      prefix: _kind == MediaShareCardKind.cinemaTicket
          ? 'daeri_ticket'
          : 'daeri_library',
    );
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _share() async {
    if (_busy) return;
    setState(() => _busy = true);
    await CardCaptureHelper.shareImage(
      context,
      _repaintKey,
      prefix: _kind == MediaShareCardKind.cinemaTicket
          ? 'daeri_ticket'
          : 'daeri_library',
      text: widget.title.toLowerCase(),
    );
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 26),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.86,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Center(child: DaeriSheetHandle()),
              const SizedBox(height: 12),
              Text(
                _kind == MediaShareCardKind.cinemaTicket
                    ? 'cinema ticket card'
                    : 'library loan card',
                style: AppTextStyles.titleLarge.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              DaeriSegmentBar<MediaShareCardKind>(
                options: const [
                  DaeriSegmentOption(
                    value: MediaShareCardKind.cinemaTicket,
                    label: 'cinema ticket',
                  ),
                  DaeriSegmentOption(
                    value: MediaShareCardKind.libraryCard,
                    label: 'library card',
                  ),
                ],
                selected: _kind,
                onChanged: (v) => setState(() => _kind = v),
              ),
              const SizedBox(height: 14),
              Center(
                child: RepaintBoundary(
                  key: _repaintKey,
                  child: _kind == MediaShareCardKind.cinemaTicket
                      ? _CinemaTicketCanvas(widget: widget)
                      : _LibraryCardCanvas(widget: widget),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _busy ? null : _save,
                      icon: const Icon(
                        CupertinoIcons.arrow_down_to_line,
                        size: 16,
                      ),
                      label: const Text('save png'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: _busy ? null : _share,
                      icon: const Icon(CupertinoIcons.share, size: 16),
                      label: const Text('share card'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _CinemaTicketCanvas extends StatelessWidget {
  const _CinemaTicketCanvas({required this.widget});
  final MediaShareCardSheet widget;

  @override
  Widget build(BuildContext context) {
    final isScreens = isScreenMediaType(widget.mediaType);
    final statusLabel = mediaStatusLabel(widget.status, isScreens);
    final snippet = widget.review.trim();

    return Container(
      width: 324,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.shareBlushTop, AppColors.ticketLavenderEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: CustomPaint(
        painter: _TicketStubPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'daeri cinema · admit one',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.roseDark,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.8,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.mediaType.toLowerCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.lavenderDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MiniPoster(coverUrl: widget.coverUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title.toLowerCase(),
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.creator != null &&
                            widget.creator!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.creator!.toLowerCase(),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        if (widget.rating > 0)
                          _StaticStarRow(rating: widget.rating, size: 14),
                        const SizedBox(height: 6),
                        Text(
                          [
                            statusLabel,
                            if (widget.isRewatch)
                              '${isScreens ? 'rewatch' : 'reread'} ${widget.rewatchCount > 0 ? widget.rewatchCount : 1}x',
                          ].join(' · '),
                          style: AppTextStyles.caption.copyWith(
                            color: AppColors.textSecondary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (snippet.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(
                  '"$snippet"',
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    fontStyle: FontStyle.italic,
                    height: 1.4,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      (widget.dateLabel ?? 'personal screening').toLowerCase(),
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.textSecondary,
                        fontSize: 10.5,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'no. ${(widget.title.hashCode.abs() % 8999) + 1000}',
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.roseDark,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                      fontSize: 10.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LibraryCardCanvas extends StatelessWidget {
  const _LibraryCardCanvas({required this.widget});
  final MediaShareCardSheet widget;

  @override
  Widget build(BuildContext context) {
    final isScreens = isScreenMediaType(widget.mediaType);
    final statusLabel = mediaStatusLabel(widget.status, isScreens);
    final snippet = widget.review.trim();

    return Container(
      width: 324,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.cream, AppColors.libraryCreamEnd],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: CustomPaint(
        painter: _LibraryCardPainter(),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'daeri little library · checkout card',
                      style: AppTextStyles.caption.copyWith(
                        color: AppColors.amberDark,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.6,
                        fontSize: 10,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    widget.mediaType.toLowerCase(),
                    style: AppTextStyles.caption.copyWith(
                      color: AppColors.sageDark,
                      fontWeight: FontWeight.w800,
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _MiniPoster(coverUrl: widget.coverUrl),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.title.toLowerCase(),
                          style: AppTextStyles.titleMedium.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w800,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        if (widget.creator != null &&
                            widget.creator!.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            widget.creator!.toLowerCase(),
                            style: AppTextStyles.caption.copyWith(
                              color: AppColors.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                        const SizedBox(height: 6),
                        if (widget.rating > 0)
                          _StaticStarRow(rating: widget.rating, size: 14),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              _LedgerRow('status', statusLabel),
              if (widget.dateLabel != null && widget.dateLabel!.isNotEmpty)
                _LedgerRow('date logged', widget.dateLabel!.toLowerCase()),
              if (widget.isRewatch)
                _LedgerRow(
                  'revisit',
                  '${widget.rewatchCount > 0 ? widget.rewatchCount : 1}x',
                ),
              if (snippet.isNotEmpty) ...[
                const SizedBox(height: 8),
                Text(
                  snippet,
                  style: AppTextStyles.bodyMedium.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.45,
                  ),
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _LedgerRow extends StatelessWidget {
  const _LedgerRow(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 5),
      child: Row(
        children: [
          SizedBox(
            width: 82,
            child: Text(
              label,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.textPrimary,
                fontWeight: FontWeight.w700,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

class _StaticStarRow extends StatelessWidget {
  const _StaticStarRow({required this.rating, this.size = 14});
  final double rating;
  final double size;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final full = rating >= i + 1;
        final half = !full && rating >= i + 0.5;
        return Icon(
          full
              ? Icons.star_rounded
              : (half ? Icons.star_half_rounded : Icons.star_outline_rounded),
          size: size,
          color: (full || half) ? AppColors.starGold : AppColors.textHint,
        );
      }),
    );
  }
}

class _MiniPoster extends StatelessWidget {
  const _MiniPoster({this.coverUrl});
  final String? coverUrl;

  @override
  Widget build(BuildContext context) {
    final hasCover = coverUrl != null && coverUrl!.isNotEmpty;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 64,
        height: 92,
        child: hasCover
            ? DaeriCachedImage(source: coverUrl!, fit: BoxFit.cover)
            : Container(
                color: AppColors.dustyRose.withAlpha(70),
                alignment: Alignment.center,
                child: const Icon(
                  CupertinoIcons.film,
                  color: AppColors.roseDark,
                  size: 24,
                ),
              ),
      ),
    );
  }
}

class _TicketStubPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    const radius = 14.0;
    const notchRadius = 9.0;
    final notchY = size.height - 42;

    final path = Path()
      ..moveTo(radius, 0)
      ..lineTo(size.width - radius, 0)
      ..quadraticBezierTo(size.width, 0, size.width, radius)
      ..lineTo(size.width, notchY - notchRadius)
      ..arcToPoint(
        Offset(size.width, notchY + notchRadius),
        radius: const Radius.circular(notchRadius),
        clockwise: false,
      )
      ..lineTo(size.width, size.height - radius)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - radius,
        size.height,
      )
      ..lineTo(radius, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - radius)
      ..lineTo(0, notchY + notchRadius)
      ..arcToPoint(
        Offset(0, notchY - notchRadius),
        radius: const Radius.circular(notchRadius),
        clockwise: false,
      )
      ..lineTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..close();

    final fillPaint = Paint()..color = AppColors.shareBlushCard;
    canvas.drawShadow(path, AppColors.textPrimary.withAlpha(35), 8, false);
    canvas.drawPath(path, fillPaint);

    final borderPaint = Paint()
      ..color = AppColors.dustyRose.withAlpha(180)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawPath(path, borderPaint);

    // Dashed perforation line
    final dashPaint = Paint()
      ..color = AppColors.roseDark.withAlpha(110)
      ..strokeWidth = 1.1;
    var x = notchRadius + 6;
    while (x < size.width - notchRadius - 6) {
      canvas.drawLine(Offset(x, notchY), Offset(x + 5, notchY), dashPaint);
      x += 9;
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class _LibraryCardPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final rect = RRect.fromRectAndRadius(
      Offset.zero & size,
      const Radius.circular(14),
    );
    canvas.drawRRect(rect, Paint()..color = AppColors.libraryPaperBg);
    canvas.drawRRect(
      rect,
      Paint()
        ..color = AppColors.libraryPaperBorder
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Horizontal ruled ledger lines
    final linePaint = Paint()
      ..color = AppColors.libraryRuleLine
      ..strokeWidth = 0.9;
    for (double y = 34; y < size.height - 12; y += 22) {
      canvas.drawLine(Offset(14, y), Offset(size.width - 14, y), linePaint);
    }

    // Subtle double top rule
    final topRule = Paint()
      ..color = AppColors.roseDark.withAlpha(115)
      ..strokeWidth = 1.2;
    canvas.drawLine(Offset(14, 34), Offset(size.width - 14, 34), topRule);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
