import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:dio/dio.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/utils/daeri_cache.dart';
import '../../core/widgets/widgets.dart';

/// Pure-Dart location picker supporting OpenStreetMap Nominatim place search,
/// 1-tap suggestions from today's plan & recent places, and offline manual entry.
class LocationPickerSheet extends StatefulWidget {
  const LocationPickerSheet({super.key, this.initial});

  final LocationAttachment? initial;

  /// Returns a [LocationAttachment], or `null` if cancelled.
  /// Pass [allowClear] and inspect [LocationPickerResult] via [showResult] when
  /// caller needs to distinguish cancel vs clear.
  static Future<LocationPickerResult?> showResult(
    BuildContext context, {
    LocationAttachment? initial,
  }) {
    return showDaeriBottomSheet<LocationPickerResult>(
      context,
      builder: (_) => LocationPickerSheet(initial: initial),
    );
  }

  static Future<LocationAttachment?> show(
    BuildContext context, {
    LocationAttachment? initial,
  }) async {
    final res = await showResult(context, initial: initial);
    if (res == null || res.cleared) return null;
    return res.location;
  }

  @override
  State<LocationPickerSheet> createState() => _LocationPickerSheetState();
}

class LocationPickerResult {
  const LocationPickerResult.selected(this.location) : cleared = false;
  const LocationPickerResult.cleared()
    : location = null,
      cleared = true;

  final LocationAttachment? location;
  final bool cleared;
}

class _LocationPickerSheetState extends State<LocationPickerSheet> {
  final _searchCtrl = TextEditingController();
  final _manualNameCtrl = TextEditingController();
  final _manualAddressCtrl = TextEditingController();
  final _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 10),
      headers: const {'User-Agent': 'DaeriJournalApp/1.0 (personal diary)'},
    ),
  );

  Timer? _debounce;
  int _searchSeq = 0;
  bool _isLoading = false;
  bool _manualMode = false;
  String? _error;
  List<LocationAttachment> _results = const [];

  @override
  void initState() {
    super.initState();
    if (widget.initial != null) {
      _manualNameCtrl.text = widget.initial!.name;
      _manualAddressCtrl.text = widget.initial!.address ?? '';
    }
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchCtrl.dispose();
    _manualNameCtrl.dispose();
    _manualAddressCtrl.dispose();
    super.dispose();
  }

  List<LocationAttachment> _todayPlanLocations(BuildContext context) {
    try {
      final plan = context.read<PlanEventProvider>();
      final today = plan.eventsForDate(DateTime.now());
      final seen = <String>{};
      final out = <LocationAttachment>[];
      for (final ev in today) {
        final raw = ev.location?.trim() ?? '';
        if (raw.isEmpty) continue;
        if (seen.add(raw.toLowerCase())) {
          out.add(LocationAttachment(name: raw));
        }
      }
      return out;
    } on ProviderNotFoundException {
      return const [];
    }
  }

  List<LocationAttachment> _recentLocations(BuildContext context) {
    try {
      return context.read<JournalProvider>().recentLocations.take(10).toList();
    } on ProviderNotFoundException {
      return const [];
    }
  }

  void _onSearchChanged(String raw) {
    _debounce?.cancel();
    final q = raw.trim();
    if (q.length < 2) {
      setState(() {
        _results = const [];
        _isLoading = false;
        _error = null;
      });
      return;
    }
    _debounce = Timer(const Duration(milliseconds: 420), () => _searchPlaces(q));
  }

  Future<void> _searchPlaces(String query) async {
    final seq = ++_searchSeq;
    setState(() {
      _isLoading = true;
      _error = null;
    });

    final cacheKey = 'nominatim:${query.toLowerCase()}';
    final cached = await DaeriCacheService.instance.getJson(
      cacheKey,
      ttl: const Duration(days: 7),
    );
    if (cached is List) {
      if (!mounted || seq != _searchSeq) return;
      setState(() {
        _results = _parseNominatimList(cached);
        _isLoading = false;
      });
      return;
    }

    try {
      final resp = await _dio.get<dynamic>(
        'https://nominatim.openstreetmap.org/search',
        queryParameters: {
          'q': query,
          'format': 'jsonv2',
          'limit': '8',
          'addressdetails': '1',
        },
      );
      if (!mounted || seq != _searchSeq) return;
      if (resp.statusCode == 200 && resp.data is List) {
        final list = resp.data as List<dynamic>;
        await DaeriCacheService.instance.putJson(cacheKey, list);
        if (!mounted || seq != _searchSeq) return;
        setState(() {
          _results = _parseNominatimList(list);
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _error = 'could not fetch places right now — you can still type manually';
        });
      }
    } catch (_) {
      final stale = await DaeriCacheService.instance.getJson(
        cacheKey,
        allowStale: true,
      );
      if (!mounted || seq != _searchSeq) return;
      if (stale is List) {
        setState(() {
          _results = _parseNominatimList(stale);
          _isLoading = false;
        });
      } else {
        setState(() {
          _isLoading = false;
          _error = 'offline — use recent places or add custom place below';
        });
      }
    }
  }

  static List<LocationAttachment> _parseNominatimList(List<dynamic> rawList) {
    final out = <LocationAttachment>[];
    for (final item in rawList) {
      if (item is! Map) continue;
      final displayName = (item['display_name'] ?? '').toString().trim();
      final nameField = (item['name'] ?? '').toString().trim();
      final parts = displayName
          .split(',')
          .map((e) => e.trim())
          .where((e) => e.isNotEmpty)
          .toList();
      final name = nameField.isNotEmpty
          ? nameField
          : (parts.isNotEmpty ? parts.first : '');
      if (name.isEmpty) continue;

      final addrMap = item['address'] is Map ? item['address'] as Map : null;
      final city = (addrMap?['city'] ??
              addrMap?['town'] ??
              addrMap?['village'] ??
              addrMap?['county'] ??
              addrMap?['state'] ??
              '')
          .toString()
          .trim();
      final country = (addrMap?['country'] ?? '').toString().trim();
      final addressPieces = [
        if (city.isNotEmpty && city.toLowerCase() != name.toLowerCase()) city,
        if (country.isNotEmpty && country.toLowerCase() != name.toLowerCase())
          country,
      ];
      final fallbackAddr = parts.length > 1
          ? parts.skip(1).take(2).join(', ')
          : null;
      final address = addressPieces.isNotEmpty
          ? addressPieces.join(', ')
          : fallbackAddr;

      final lat = double.tryParse((item['lat'] ?? '').toString());
      final lng = double.tryParse((item['lon'] ?? '').toString());
      out.add(
        LocationAttachment(
          name: name.toLowerCase(),
          address: address?.toLowerCase(),
          lat: lat,
          lng: lng,
        ),
      );
    }
    return out;
  }

  void _select(LocationAttachment loc) {
    Navigator.pop(context, LocationPickerResult.selected(loc));
  }

  void _submitManual() {
    final name = _manualNameCtrl.text.trim();
    if (name.isEmpty) return;
    final addr = _manualAddressCtrl.text.trim();
    _select(
      LocationAttachment(
        name: name.toLowerCase(),
        address: addr.isEmpty ? null : addr.toLowerCase(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final todayPlanPlaces = _todayPlanLocations(context);
    final recentPlaces = _recentLocations(context);
    final queryText = _searchCtrl.text.trim();

    return Padding(
      padding: EdgeInsets.fromLTRB(
        20,
        10,
        20,
        MediaQuery.of(context).viewInsets.bottom + 24,
      ),
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Center(child: DaeriSheetHandle()),
            const SizedBox(height: 12),
            Row(
              children: [
                Text(
                  'add location',
                  style: AppTextStyles.titleLarge.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const Spacer(),
                TextButton(
                  onPressed: () => setState(() => _manualMode = !_manualMode),
                  child: Text(_manualMode ? 'search places' : 'custom place'),
                ),
                if (widget.initial != null)
                  TextButton(
                    onPressed: () => Navigator.pop(
                      context,
                      const LocationPickerResult.cleared(),
                    ),
                    child: Text(
                      'remove',
                      style: TextStyle(color: AppColors.error),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 8),
            if (_manualMode) ...[
              TextField(
                controller: _manualNameCtrl,
                autofocus: true,
                textInputAction: TextInputAction.next,
                decoration: const InputDecoration(
                  labelText: 'place name (e.g. kopi kenangan, my room)',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _manualAddressCtrl,
                textInputAction: TextInputAction.done,
                onSubmitted: (_) => _submitManual(),
                decoration: const InputDecoration(
                  labelText: 'city or area (optional)',
                ),
              ),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submitManual,
                  child: const Text('attach location'),
                ),
              ),
            ] else ...[
              TextField(
                controller: _searchCtrl,
                onChanged: _onSearchChanged,
                textInputAction: TextInputAction.search,
                onSubmitted: (v) {
                  if (v.trim().length >= 2) _searchPlaces(v.trim());
                },
                decoration: InputDecoration(
                  hintText: 'search cafe, park, city, or type custom...',
                  prefixIcon: Icon(
                    CupertinoIcons.search,
                    size: 18,
                    color: c.textHint,
                  ),
                  suffixIcon: queryText.isNotEmpty
                      ? IconButton(
                          icon: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: 18,
                            color: c.textHint,
                          ),
                          onPressed: () {
                            _searchCtrl.clear();
                            _onSearchChanged('');
                          },
                        )
                      : null,
                ),
              ),
              const SizedBox(height: 10),
              Flexible(
                child: SingleChildScrollView(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (queryText.isNotEmpty) ...[
                        _PlaceTile(
                          icon: CupertinoIcons.plus_circle_fill,
                          title: 'use "${queryText.toLowerCase()}"',
                          subtitle: 'attach as custom place (offline)',
                          accent: AppColors.roseDark,
                          onTap: () => _select(
                            LocationAttachment(name: queryText.toLowerCase()),
                          ),
                        ),
                        const SizedBox(height: 8),
                      ],
                      if (_isLoading)
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 16),
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_error != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(_error!, style: AppTextStyles.caption),
                        )
                      else if (_results.isNotEmpty) ...[
                        _SectionLabel('search results'),
                        const SizedBox(height: 6),
                        ..._results.map(
                          (loc) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _PlaceTile(
                              icon: CupertinoIcons.placemark_fill,
                              title: loc.name,
                              subtitle: loc.address,
                              accent: AppColors.roseDark,
                              onTap: () => _select(loc),
                            ),
                          ),
                        ),
                      ],
                      if (todayPlanPlaces.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _SectionLabel("from today's plan"),
                        const SizedBox(height: 6),
                        ...todayPlanPlaces.map(
                          (loc) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _PlaceTile(
                              icon: CupertinoIcons.calendar,
                              title: loc.name.toLowerCase(),
                              subtitle: 'scheduled today',
                              accent: AppColors.lavenderDark,
                              onTap: () => _select(
                                LocationAttachment(
                                  name: loc.name.toLowerCase(),
                                  address: loc.address?.toLowerCase(),
                                  lat: loc.lat,
                                  lng: loc.lng,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                      if (recentPlaces.isNotEmpty) ...[
                        const SizedBox(height: 6),
                        _SectionLabel('recent places'),
                        const SizedBox(height: 6),
                        ...recentPlaces.map(
                          (loc) => Padding(
                            padding: const EdgeInsets.only(bottom: 6),
                            child: _PlaceTile(
                              icon: CupertinoIcons.clock,
                              title: loc.name.toLowerCase(),
                              subtitle: loc.address?.toLowerCase(),
                              accent: AppColors.sageDark,
                              onTap: () => _select(loc),
                            ),
                          ),
                        ),
                      ],
                      if (queryText.isEmpty &&
                          todayPlanPlaces.isEmpty &&
                          recentPlaces.isEmpty)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            'search a place above or tap "custom place" to type any spot offline.',
                            style: AppTextStyles.caption,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: AppTextStyles.caption.copyWith(
        color: context.daeriColors.textSecondary,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _PlaceTile extends StatelessWidget {
  const _PlaceTile({
    required this.icon,
    required this.title,
    this.subtitle,
    required this.accent,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.surfaceAlt,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: c.divider),
        ),
        child: Row(
          children: [
            Container(
              width: 30,
              height: 30,
              decoration: BoxDecoration(
                color: accent.withAlpha(c.isDark ? 55 : 40),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 15, color: accent),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.labelLarge.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      style: AppTextStyles.caption,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 14, color: c.textHint),
          ],
        ),
      ),
    );
  }
}
