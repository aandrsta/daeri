import 'package:material_ui/material_ui.dart';
import 'app_colors.dart';

enum AppFont {
  nunito('Nunito', 'nunito'),
  quicksand('Quicksand', 'quicksand'),
  fredoka('Fredoka', 'fredoka'),
  mali('Mali', 'mali'),
  gaegu('Gaegu', 'gaegu'),
  varelaRound('VarelaRound', 'varela round'),
  baloo2('Baloo2', 'baloo 2'),
  departureMono('DepartureMono', 'departure mono'),
  daeriEmoji('DaeriEmoji', 'daeri emoji'),
  patrickHand('Patrick Hand', 'patrick hand');

  const AppFont(this.family, this.displayLabel);
  final String family;
  final String displayLabel;
}

enum AppFontWeight {
  regular(FontWeight.w400),
  medium(FontWeight.w500),
  bold(FontWeight.w700);

  const AppFontWeight(this.value);
  final FontWeight value;
}

class AppTextStyles {
  AppTextStyles._();

  static const List<String> emojiFallback = ['DaeriEmoji', 'Nunito'];

  // Primary styles omit hardcoded `color` so they inherit `DefaultTextStyle`
  // (`colorScheme.onSurface`), staying accessible in both light & dark modes.
  static const TextStyle displayLarge = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 28,
    fontWeight: FontWeight.w800,
    letterSpacing: -0.5,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 22,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle titleLarge = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 18,
    fontWeight: FontWeight.w700,
  );

  static const TextStyle titleMedium = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 16,
    fontWeight: FontWeight.w600,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 15,
    height: 1.6,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 13,
    height: 1.5,
  );

  // Editors and published entries use the same themed weight.
  static TextStyle daetBodyOf(BuildContext context) {
    final body = Theme.of(context).textTheme.bodyLarge;
    return daetBody.copyWith(
      fontFamily: body?.fontFamily,
      fontWeight: body?.fontWeight,
    );
  }

  static const TextStyle daetBody = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 14.5,
    fontWeight: FontWeight.w700,
    height: 1.45,
  );

  static const TextStyle labelLarge = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.1,
  );

  static const TextStyle labelSmall = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 11,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.2,
  );

  // Contrast-safe muted caption style (`#9E87AE` / `#B89BB8` is legible on
  // light & dark cards; prefer `captionOf(context)` for exact theme tuning).
  static const TextStyle caption = TextStyle(
    fontFamilyFallback: emojiFallback,
    fontSize: 11,
    fontWeight: FontWeight.w400,
    color: AppColors.textHint,
  );

  static TextStyle captionOf(BuildContext context) =>
      caption.copyWith(color: context.daeriColors.textSecondary);

  static TextStyle mutedOf(BuildContext context) =>
      bodyMedium.copyWith(color: context.daeriColors.textSecondary);
}
