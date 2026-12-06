import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/providers.dart';
import '../../core/models/models.dart';

class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key, this.embedded = false});
  final bool embedded;

  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  String? _selected;
  int _energy = 50, _anxiety = 50, _motivation = 50;
  final _noteCtrl = TextEditingController();

  static const _emotions = [
    ('🫶', 'Cozy',        AppColors.moodCozy),
    ('🌸', 'Soft',        AppColors.moodSoft),
    ('😊', 'Happy',       AppColors.moodHappy),
    ('🌀', 'Anxious',     AppColors.moodAnxious),
    ('🔥', 'Burnt out',   AppColors.moodBurntOut),
    ('🎯', 'Hyperfocused',AppColors.moodFocused),
    ('🌊', 'Overwhelmed', AppColors.moodOverwhelm),
    ('🥺', 'Sad',         AppColors.moodSad),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<MoodProvider>().loadLogs();
    });
  }

  @override
  void dispose() {
    _noteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mood = context.watch<MoodProvider>();

    final content = SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
            if (mood.hasCheckedInToday)
              _AlreadyCheckedIn(log: mood.todayLog!)
            else ...[
              // Emotion bubbles
              const DaeriSectionHeader(
                title: 'how are you feeling today?',
                subtitle: 'Pick what resonates most right now',
              ),
              const SizedBox(height: 16),
              GridView.count(
                crossAxisCount: 4,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 8,
                childAspectRatio: 0.75,
                children: _emotions.map((e) => MoodBubble(
                  emoji: e.$1,
                  label: e.$2,
                  color: e.$3,
                  isSelected: _selected == e.$2,
                  onTap: () => setState(() => _selected = e.$2),
                )).toList(),
              ),
              const SizedBox(height: 24),

              // Sliders
              const DaeriSectionHeader(title: 'energy levels'),
              const SizedBox(height: 12),
              _MoodSlider(
                label: 'energy',
                value: _energy,
                onChanged: (v) => setState(() => _energy = v),
              ),
              const SizedBox(height: 10),
              _MoodSlider(
                label: '🌀 anxiety',
                value: _anxiety,
                onChanged: (v) => setState(() => _anxiety = v),
              ),
              const SizedBox(height: 10),
              _MoodSlider(
                label: '🎯 motivation',
                value: _motivation,
                onChanged: (v) => setState(() => _motivation = v),
              ),
              const SizedBox(height: 20),

              // Note
              const DaeriSectionHeader(title: 'any note? (optional)'),
              const SizedBox(height: 10),
              TextField(
                controller: _noteCtrl,
                maxLines: 3,
                decoration: const InputDecoration(
                  hintText: 'what\'s behind this feeling?',
                ),
              ),
              const SizedBox(height: 20),

              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _selected == null ? null : _save,
                  child: const Text('log mood 🌙'),
                ),
              ),
            ],

            // History
            const SizedBox(height: 28),
            const DaeriSectionHeader(
              title: 'recent moods',
              subtitle: 'Your mood history',
            ),
            const SizedBox(height: 12),
            if (mood.logs.isEmpty)
              const DaeriEmptyState(
                emoji: '🌙',
                title: 'no mood logs yet',
                subtitle: 'Check in daily to see your patterns',
              )
            else
              ListView.separated(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                itemCount: mood.logs.take(7).length,
                separatorBuilder: (_, _) => const SizedBox(height: 8),
                itemBuilder: (context, i) => _MoodHistoryTile(log: mood.logs[i]),
              ),
          ],
        ),
      );
    if (widget.embedded) return content;
    return Scaffold(
      appBar: AppBar(title: const Text('mood')),
      body: content,
    );
  }

  Future<void> _save() async {
    if (_selected == null) return;
    await context.read<MoodProvider>().logMood(
          emotion: _selected!,
          energy: _energy,
          anxiety: _anxiety,
          motivation: _motivation,
          note: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
  }
}

class _AlreadyCheckedIn extends StatelessWidget {
  const _AlreadyCheckedIn({required this.log});
  final MoodLog log;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      color: AppColors.lavender.withAlpha(60),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('today\'s mood', style: AppTextStyles.titleMedium),
          const SizedBox(height: 12),
          Text(log.emotion, style: AppTextStyles.displayMedium),
          const SizedBox(height: 8),
          Row(children: [
            _MiniStat('⚡', log.energy),
            const SizedBox(width: 16),
            _MiniStat('🌀', log.anxiety),
            const SizedBox(width: 16),
            _MiniStat('🎯', log.motivation),
          ]),
          if (log.note != null) ...[
            const SizedBox(height: 8),
            Text(log.note!, style: AppTextStyles.bodyMedium),
          ],
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.emoji, this.value);
  final String emoji;
  final int value;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(emoji, style: const TextStyle(fontSize: 14)),
      const SizedBox(width: 4),
      Text('$value', style: AppTextStyles.labelLarge),
    ],
  );
}

class _MoodSlider extends StatelessWidget {
  const _MoodSlider({
    required this.label,
    required this.value,
    required this.onChanged,
  });
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(label, style: AppTextStyles.labelLarge),
            const Spacer(),
            Text('$value', style: AppTextStyles.caption),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            trackHeight: 6,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 10),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
            activeTrackColor: AppColors.lavenderDark,
            inactiveTrackColor: AppColors.lavender.withAlpha(80),
            thumbColor: AppColors.lavenderDark,
            overlayColor: AppColors.lavender.withAlpha(60),
          ),
          child: Slider(
            value: value.toDouble(),
            min: 0,
            max: 100,
            onChanged: (v) => onChanged(v.round()),
          ),
        ),
      ],
    );
  }
}

class _MoodHistoryTile extends StatelessWidget {
  const _MoodHistoryTile({required this.log});
  final MoodLog log;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          Text(
            _emoji(log.emotion),
            style: const TextStyle(fontSize: 28),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(log.emotion, style: AppTextStyles.labelLarge),
                Text(
                  '${log.date.day}/${log.date.month}/${log.date.year}',
                  style: AppTextStyles.caption,
                ),
              ],
            ),
          ),
          Row(children: [
            _MiniStat('⚡', log.energy),
            const SizedBox(width: 10),
            _MiniStat('🎯', log.motivation),
          ]),
        ],
      ),
    );
  }

  String _emoji(String e) {
    const map = {
      'Cozy': '🫶', 'Soft': '🌸', 'Happy': '😊', 'Anxious': '🌀',
      'Burnt out': '🔥', 'Hyperfocused': '🎯', 'Overwhelmed': '🌊', 'Sad': '🥺',
    };
    return map[e] ?? '🌙';
  }
}
