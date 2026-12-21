import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Inserts [emoji] at the current cursor/selection position of [controller].
void insertEmojiAtCursor(TextEditingController controller, String emoji) {
  final text = controller.text;
  final sel = controller.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;

  final nextText = text.substring(0, start) + emoji + text.substring(end);
  final nextOffset = start + emoji.length;

  controller.value = TextEditingValue(
    text: nextText,
    selection: TextSelection.collapsed(offset: nextOffset),
  );
}

class _EmojiCategory {
  final String label;
  final List<String> emojis;
  const _EmojiCategory(this.label, this.emojis);
}

const _kEmojiCategories = [
  _EmojiCategory('Cozy', [
    '🌸', '✨', '🫶', '🌙', '☁️', '🌷', '🍓', '🍵',
    '🎀', '🫧', '🦋', '💫', '🍂', '☕', '💌', '🧸',
    '🪴', '🕯️', '🪻', '🤍', '🐚', '🍓', '🍡', '🦢',
  ]),
  _EmojiCategory('Faces', [
    '😊', '🥺', '😂', '😭', '😍', '🥰', '😌', '😴',
    '🤯', '🥳', '😎', '🤔', '😅', '😬', '🙄', '🫠',
    '🥹', '😇', '🤗', '🤭', '😋', '😜', '😔', '😩',
  ]),
  _EmojiCategory('Moods', [
    '🩷', '❤️', '🩵', '💜', '💛', '🧡', '🔥', '🌀',
    '🎯', '🌧️', '⚡', '🌈', '⭐', '🌻', '🍀', '🎵',
    '🎶', '💤', '💭', '🫶', '👏', '🙌', '🤞', '💪',
  ]),
  _EmojiCategory('Daily', [
    '🍰', '🥐', '🧋', '🍜', '🍣', '🍩', '🍪', '🥑',
    '🎧', '📚', '✏️', '💻', '🎮', '📷', '🛍️', '✈️',
    '🚲', '🐱', '🐶', '🐰', '🎬', '🎨', '📝', '🏠',
  ]),
];

/// Bottom sheet emoji picker for Daets & Replies.
class EmojiPickerSheet extends StatefulWidget {
  const EmojiPickerSheet({super.key, required this.onEmojiSelected});

  final ValueChanged<String> onEmojiSelected;

  static Future<void> show(
    BuildContext context, {
    required ValueChanged<String> onEmojiSelected,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      backgroundColor: context.daeriColors.cardBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => EmojiPickerSheet(onEmojiSelected: onEmojiSelected),
    );
  }

  @override
  State<EmojiPickerSheet> createState() => _EmojiPickerSheetState();
}

class _EmojiPickerSheetState extends State<EmojiPickerSheet> {
  int _selectedCategory = 0;

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final category = _kEmojiCategories[_selectedCategory];
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 12, 16, bottomPad + 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: c.divider,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 12),
          // Category pills
          SizedBox(
            height: 34,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: _kEmojiCategories.length,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final selected = idx == _selectedCategory;
                return ChoiceChip(
                  label: Text(
                    _kEmojiCategories[idx].label.toLowerCase(),
                    style: AppTextStyles.labelSmall.copyWith(
                      color: selected ? c.textPrimary : c.textSecondary,
                      fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                    ),
                  ),
                  selected: selected,
                  selectedColor: AppColors.dustyRose.withAlpha(c.isDark ? 90 : 110),
                  backgroundColor: c.surfaceAlt,
                  side: BorderSide(
                    color: selected ? AppColors.dustyRose : c.divider,
                  ),
                  onSelected: (_) => setState(() => _selectedCategory = idx),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: category.emojis.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 8,
              mainAxisSpacing: 6,
              crossAxisSpacing: 6,
            ),
            itemBuilder: (_, idx) {
              final emoji = category.emojis[idx];
              return InkWell(
                borderRadius: BorderRadius.circular(12),
                onTap: () => widget.onEmojiSelected(emoji),
                child: Center(
                  child: Text(emoji, style: const TextStyle(fontSize: 24)),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
