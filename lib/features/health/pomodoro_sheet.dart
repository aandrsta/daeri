import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/models/models.dart';
import '../../core/providers/providers.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';

class PomodoroSheet extends StatefulWidget {
  const PomodoroSheet({super.key, required this.todo});

  final TodoModel todo;

  static Future<void> show(BuildContext context, TodoModel todo) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).cardTheme.color ?? AppColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => PomodoroSheet(todo: todo),
    );
  }

  @override
  State<PomodoroSheet> createState() => _PomodoroSheetState();
}

class _PomodoroSheetState extends State<PomodoroSheet> {
  static const _presets = [15, 25, 50];
  int _selectedMinutes = 25;
  int _remainingSeconds = 25 * 60;
  bool _isRunning = false;
  bool _completed = false;
  Timer? _timer;

  int get _totalSeconds => _selectedMinutes * 60;
  double get _progress =>
      _totalSeconds == 0 ? 0 : 1 - (_remainingSeconds / _totalSeconds);

  void _selectPreset(int minutes) {
    if (_isRunning) return;
    setState(() {
      _selectedMinutes = minutes;
      _remainingSeconds = minutes * 60;
      _completed = false;
    });
  }

  void _toggleTimer() {
    if (_isRunning) {
      _timer?.cancel();
      setState(() => _isRunning = false);
      return;
    }
    setState(() => _isRunning = true);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      if (_remainingSeconds <= 1) {
        timer.cancel();
        setState(() {
          _remainingSeconds = 0;
          _isRunning = false;
          _completed = true;
        });
        _claimFocusReward();
      } else {
        setState(() => _remainingSeconds -= 1);
      }
    });
  }

  void _reset() {
    _timer?.cancel();
    setState(() {
      _isRunning = false;
      _completed = false;
      _remainingSeconds = _selectedMinutes * 60;
    });
  }

  Future<void> _claimFocusReward() async {
    final rpg = context.read<RpgProvider>();
    final res = await rpg.claimFocusBonus(minutes: _selectedMinutes);
    if (!mounted) return;
    final lvl = res.leveledUp ? ' · level up!' : '';
    DaeriToast.show(
      context,
      message:
          'focus complete! +${res.expGained} exp · +${res.shardsGained} shards$lvl',
    );
  }

  String _formatClock(int totalSec) {
    final m = (totalSec ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(
                color: context.daeriColors.divider,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Text(
              'focus timer',
              style: AppTextStyles.titleMedium.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              widget.todo.title.toLowerCase(),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: AppTextStyles.bodyMedium.copyWith(
                color: context.daeriColors.textSecondary,
              ),
            ),
            const SizedBox(height: 16),

            // Preset pills
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: _presets.map((m) {
                final active = _selectedMinutes == m;
                return Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: DaeriFilterChip(
                    label: '${m}m',
                    selected: active,
                    onTap: () => _selectPreset(m),
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 22),

            // Circular timer display
            SizedBox(
              width: 170,
              height: 170,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CircularProgressIndicator(
                    value: _progress.clamp(0.0, 1.0),
                    strokeWidth: 10,
                    backgroundColor: AppColors.dustyRose.withAlpha(65),
                    valueColor: AlwaysStoppedAnimation(
                      _completed ? AppColors.sageDark : AppColors.roseDark,
                    ),
                    strokeCap: StrokeCap.round,
                  ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _formatClock(_remainingSeconds),
                          style: AppTextStyles.displayLarge.copyWith(
                            fontSize: 34,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _completed
                              ? 'session done'
                              : (_isRunning ? 'stay focused' : 'ready'),
                          style: AppTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),

            Text(
              'finish a session to earn +$_selectedMinutes exp & bonus shards',
              style: AppTextStyles.caption.copyWith(
                color: context.daeriColors.textSecondary,
              ),
            ),
            const SizedBox(height: 18),

            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _reset,
                    style: OutlinedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    child: const Text('reset'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _completed ? null : _toggleTimer,
                    style: ElevatedButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(vertical: 13),
                    ),
                    icon: Icon(
                      _isRunning
                          ? CupertinoIcons.pause_fill
                          : CupertinoIcons.play_fill,
                      size: 16,
                    ),
                    label: Text(_isRunning ? 'pause' : 'start focus'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
