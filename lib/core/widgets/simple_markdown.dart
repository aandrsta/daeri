import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';
import '../theme/app_colors.dart';
import '../theme/app_text_styles.dart';

/// Wraps the current selection in [controller] with [prefix] and [suffix],
/// inserting [placeholder] when nothing is selected.
void wrapMarkdownSelection(
  TextEditingController controller,
  String prefix,
  String suffix,
  String placeholder,
) {
  final text = controller.text;
  final sel = controller.selection;
  final start = sel.isValid ? sel.start : text.length;
  final end = sel.isValid ? sel.end : text.length;

  final selected = start != end ? text.substring(start, end) : placeholder;
  final nextText =
      text.substring(0, start) +
      prefix +
      selected +
      suffix +
      text.substring(end);

  controller.value = TextEditingValue(
    text: nextText,
    selection: TextSelection(
      baseOffset: start + prefix.length,
      extentOffset: start + prefix.length + selected.length,
    ),
  );
}

/// Renders simple markdown:
/// - Bold: `**text**`
/// - Italic: `*text*`
/// - Underline: `__text__`
/// - Strikethrough: `~~text~~`
/// - Hashtags: `#tag`
class SimpleMarkdownText extends StatelessWidget {
  const SimpleMarkdownText({
    super.key,
    required this.content,
    this.onHashtagTap,
  });

  final String content;
  final ValueChanged<String>? onHashtagTap;

  static final _tokenRegex = RegExp(
    r'(\*\*[^*]+\*\*|__[^_]+__|~~[^~]+~~|\*[^*]+\*|#[A-Za-z0-9_-]+)',
  );

  @override
  Widget build(BuildContext context) {
    final c = context.daeriColors;
    final lines = content.split('\n');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (int i = 0; i < lines.length; i++) ...[
          if (lines[i].trim().isEmpty)
            const SizedBox(height: 6)
          else
            Padding(
              padding: const EdgeInsets.only(bottom: 2),
              child: Text.rich(
                TextSpan(
                  children: _parseInline(
                    lines[i],
                    AppTextStyles.daetBody.copyWith(
                      fontFamily: Theme.of(context).textTheme.bodyLarge?.fontFamily,
                      color: c.textPrimary,
                    ),
                    c,
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  List<InlineSpan> _parseInline(
    String line,
    TextStyle baseStyle,
    DaeriColorScheme c,
  ) {
    final spans = <InlineSpan>[];
    int lastIndex = 0;

    for (final match in _tokenRegex.allMatches(line)) {
      if (match.start > lastIndex) {
        spans.add(TextSpan(
          text: line.substring(lastIndex, match.start),
          style: baseStyle,
        ));
      }

      final token = match.group(0)!;
      if (token.startsWith('**') && token.endsWith('**')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(fontWeight: FontWeight.w800),
        ));
      } else if (token.startsWith('__') && token.endsWith('__')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(
            decoration: TextDecoration.underline,
            decorationColor: AppColors.roseDark,
            decorationThickness: 2,
          ),
        ));
      } else if (token.startsWith('~~') && token.endsWith('~~')) {
        spans.add(TextSpan(
          text: token.substring(2, token.length - 2),
          style: baseStyle.copyWith(
            decoration: TextDecoration.lineThrough,
            color: c.textSecondary,
          ),
        ));
      } else if (token.startsWith('*') && token.endsWith('*')) {
        spans.add(TextSpan(
          text: token.substring(1, token.length - 1),
          style: baseStyle.copyWith(fontStyle: FontStyle.italic),
        ));
      } else if (token.startsWith('#')) {
        spans.add(TextSpan(
          text: token,
          style: baseStyle.copyWith(
            color: c.roseText,
            fontWeight: FontWeight.w700,
          ),
          recognizer: onHashtagTap != null
              ? (TapGestureRecognizer()..onTap = () => onHashtagTap!(token))
              : null,
        ));
      }

      lastIndex = match.end;
    }

    if (lastIndex < line.length) {
      spans.add(TextSpan(
        text: line.substring(lastIndex),
        style: baseStyle,
      ));
    }

    return spans;
  }
}
