import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../core/providers/providers.dart';
import '../../core/models/models.dart';

class JournalScreen extends StatefulWidget {
  const JournalScreen({super.key});

  @override
  State<JournalScreen> createState() => _JournalScreenState();
}

class _JournalScreenState extends State<JournalScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<JournalProvider>().loadEntries();
    });
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalProvider>();

    return Scaffold(
      appBar: AppBar(
        title: const Text('journal 📓'),
        actions: [
          IconButton(
            icon: const Icon(Icons.search_rounded),
            onPressed: () {}, // TODO: search
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _showNewEntrySheet(context),
        icon: const Icon(Icons.edit_rounded),
        label: const Text('new entry'),
      ),
      body: journal.isLoading
          ? const Center(child: CircularProgressIndicator())
          : journal.entries.isEmpty
              ? DaeriEmptyState(
                  emoji: '📝',
                  title: 'your journal is empty',
                  subtitle: 'Write your first note — it can be anything ✨',
                  action: ElevatedButton(
                    onPressed: () => _showNewEntrySheet(context),
                    child: const Text('start writing'),
                  ),
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
                  itemCount: journal.entries.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 10),
                  itemBuilder: (context, i) =>
                      _EntryCard(entry: journal.entries[i]),
                ),
    );
  }

  void _showNewEntrySheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _NewEntrySheet(),
    );
  }
}

// ── Entry Card ───────────────────────────────────────────────────────────────
class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});
  final EntryModel entry;

  @override
  Widget build(BuildContext context) {
    return DaeriCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                DateFormat('EEE, d MMM • HH:mm').format(entry.createdAt),
                style: AppTextStyles.caption,
              ),
              const Spacer(),
              if (entry.moodId != null)
                DaeriChip(label: entry.moodId!),
            ],
          ),
          const SizedBox(height: 10),
          Text(entry.body, style: AppTextStyles.bodyLarge),
          if (entry.tags.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 4,
              children: entry.tags.map((t) => DaeriChip(label: '#$t')).toList(),
            ),
          ],
        ],
      ),
    );
  }
}

// ── New Entry Bottom Sheet ───────────────────────────────────────────────────
class _NewEntrySheet extends StatefulWidget {
  const _NewEntrySheet();

  @override
  State<_NewEntrySheet> createState() => _NewEntrySheetState();
}

class _NewEntrySheetState extends State<_NewEntrySheet> {
  final _ctrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  String? _selectedMood;
  final List<String> _tags = [];

  static const _moods = [
    ('🫶', 'Cozy'), ('🌸', 'Soft'), ('😊', 'Happy'), ('🌀', 'Anxious'),
    ('🔥', 'Burnt out'), ('🎯', 'Hyperfocused'), ('🌊', 'Overwhelmed'), ('🥺', 'Sad'),
  ];

  @override
  void dispose() {
    _ctrl.dispose();
    _tagCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    return Container(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: BoxDecoration(
        color: c.cardBg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Handle bar
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: c.divider,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),
            Text('new daet', style: AppTextStyles.titleLarge),
            const SizedBox(height: 16),

            // Body text field
            TextField(
              controller: _ctrl,
              maxLines: 5,
              decoration: const InputDecoration(
                hintText: 'what\'s on your mind? 🌸',
              ),
              autofocus: true,
            ),
            const SizedBox(height: 16),

            // Mood picker
            Text('how are you feeling?', style: AppTextStyles.labelLarge),
            const SizedBox(height: 10),
            SizedBox(
              height: 80,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _moods.length,
                separatorBuilder: (_, _) => const SizedBox(width: 8),
                itemBuilder: (_, i) => MoodBubble(
                  emoji: _moods[i].$1,
                  label: _moods[i].$2,
                  color: AppColors.dustyRose,
                  isSelected: _selectedMood == _moods[i].$2,
                  onTap: () => setState(() =>
                    _selectedMood = _selectedMood == _moods[i].$2 ? null : _moods[i].$2),
                  size: 52,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Tags
            if (_tags.isNotEmpty) ...[
              Wrap(
                spacing: 6,
                children: _tags
                    .map((t) => DaeriChip(
                          label: '#$t',
                          onTap: () => setState(() => _tags.remove(t)),
                        ))
                    .toList(),
              ),
              const SizedBox(height: 10),
            ],
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tagCtrl,
                    decoration: const InputDecoration(hintText: 'Add tag…'),
                    onSubmitted: (v) {
                      if (v.trim().isNotEmpty) {
                        setState(() {
                          _tags.add(v.trim().replaceAll('#', ''));
                          _tagCtrl.clear();
                        });
                      }
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // Save button
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _save,
                child: const Text('save entry 🌸'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _save() async {
    final body = _ctrl.text.trim();
    if (body.isEmpty) return;
    await context.read<JournalProvider>().addEntry(
          body,
          moodId: _selectedMood,
          tags: _tags,
        );
    if (mounted) Navigator.pop(context);
  }
}
