import 'package:material_ui/material_ui.dart';

/// 🌸 Daeri Kawaii Color Palette
class AppColors {
  AppColors._();

  // ── Primary palette ────────────────────────────────────────────
  static const Color dustyRose    = Color(0xFFF2C4CE);
  static const Color roseDark     = Color(0xFFD98FA0);
  static const Color error        = Color(0xFFD96B78);
  static const Color lavender     = Color(0xFFC9B8E8);
  static const Color lavenderDark = Color(0xFF9B85CC);
  static const Color cream        = Color(0xFFFAF3E0);
  static const Color sage         = Color(0xFFB5C9B7);
  static const Color sageDark     = Color(0xFF7FAF83);
  static const Color sky          = Color(0xFFC2DCF0);
  static const Color skyDark      = Color(0xFF7FB8DC);

  // ── Neutrals ───────────────────────────────────────────────────
  static const Color textPrimary   = Color(0xFF3D2B3D);
  static const Color textSecondary = Color(0xFF7A5C7A);
  static const Color textHint      = Color(0xFFB89BB8);
  static const Color divider       = Color(0xFFF0E6F0);
  static const Color cardBg        = Color(0xFFFFFFFF);
  static const Color scaffoldBg    = Color(0xFFFDF7F9);

  // ── Dark mode (WCAG AA contrast-checked) ───────────────────────
  static const Color darkBg            = Color(0xFF1F1524);
  static const Color darkCard          = Color(0xFF2E2036);
  static const Color darkSurfaceAlt    = Color(0xFF3B2945);
  static const Color darkDivider       = Color(0xFF4B3556);
  static const Color darkText          = Color(0xFFF7EFFA);
  static const Color darkTextSub       = Color(0xFFC9B3D6);
  static const Color darkTextHint      = Color(0xFF9E87AE);
  static const Color darkViewerBg      = Color(0xFF1A121F);
  static const Color darkPixelBorder   = Color(0xFF8C739C);
  static const Color darkPixelBtnBorder = Color(0xFFB49AC4);
  static const Color darkPixelShadow   = Color(0xFF120B16);
  static const Color darkPixelBarBg    = Color(0xFF231829);
  static const Color darkRoseText      = Color(0xFFF4B6C4);
  static const Color darkLavenderText  = Color(0xFFD5C4F2);
  static const Color darkSageText      = Color(0xFFB6D8B9);
  static const Color darkSkyText       = Color(0xFFAAD6F2);
  static const Color darkGoldText      = Color(0xFFF6D365);

  // ── Accents & Golds ────────────────────────────────────────────
  static const Color starGold      = Color(0xFFF6B73C);
  static const Color starGoldDark  = Color(0xFFC48B16);
  static const Color starGoldDeep  = Color(0xFF8C6214);
  static const Color starGoldBg    = Color(0xFFFFF4CC);
  static const Color amber         = Color(0xFFE6A817);
  static const Color amberDark     = Color(0xFFD69A1F);
  static const Color goldMuted     = Color(0xFFC28E26);
  static const Color peach         = Color(0xFFFFD6B8);
  static const Color mint          = Color(0xFFB8DDB8);

  // ── Pixel UI ───────────────────────────────────────────────────
  static const Color pixelBorder       = Color(0xFF5D4C5C);
  static const Color pixelButtonBorder = Color(0xFF4A3649);
  static const Color pixelShadow       = Color(0xFFDCCCE0);
  static const Color pixelBarBg        = Color(0xFFF3ECF5);

  // ── Pastel Swatches (Habits, Profile Badges, Tags) ─────────────
  static const List<Color> pastelSwatches = [
    dustyRose,
    lavender,
    sage,
    sky,
    study,
    health,
    peach,
    mint,
    Color(0xFFF5D5E0), // blush pink
    Color(0xFFD8E2DC), // pastel eucalyptus
    Color(0xFFFDE2E4), // soft strawberry
    Color(0xFFE2ECE9), // seafoam mist
    Color(0xFFDFE7FD), // periwinkle
    Color(0xFFFFE5D9), // apricot cream
    Color(0xFFE8D5F5), // soft lilac
    Color(0xFFD4F0F0), // pastel aqua
  ];

  static List<Color> get badgeSwatches => pastelSwatches.sublist(0, 8);

  // ── Feature accent colors ──────────────────────────────────────
  static const Color journal = dustyRose;
  static const Color mood    = lavender;
  static const Color health  = Color(0xFFFFC2D4);   // soft pink
  static const Color habit   = sage;
  static const Color anime   = sky;
  static const Color study   = Color(0xFFFFE5A0);   // warm yellow

  // ── Mood colors ────────────────────────────────────────────────
  static const Color moodCozy       = Color(0xFFFFC8A2);
  static const Color moodSoft       = Color(0xFFF2C4CE);
  static const Color moodHappy      = Color(0xFFFFE5A0);
  static const Color moodAnxious    = Color(0xFFB8D4F0);
  static const Color moodBurntOut   = Color(0xFFD4B8D4);
  static const Color moodOverwhelm  = Color(0xFF9EB8D4);
  static const Color moodFocused    = Color(0xFF9ED4B8);
  static const Color moodSad        = Color(0xFFB8C8D4);

  // ── Share Cards, Photobooth & Paper Themes ────────────────────
  static const Color paperCreamLight    = Color(0xFFFCF7EC);
  static const Color paperBlushLight    = Color(0xFFFDF3F6);
  static const Color paperLavenderLight = Color(0xFFF7F4FC);
  static const Color paperSageLight     = Color(0xFFF3F8F3);
  static const Color paperCreamDark     = Color(0xFF28202B);
  static const Color paperBlushDark     = Color(0xFF2B1D29);
  static const Color paperLavenderDark  = Color(0xFF251E30);
  static const Color paperSageDark      = Color(0xFF1E2825);

  static const Color shareBlushTop      = Color(0xFFFCE6EC);
  static const Color shareBlushBottom   = Color(0xFFF6D4DF);
  static const Color shareBlushCard     = Color(0xFFFFFCFD);
  static const Color shareCreamBottom   = Color(0xFFF3E6C9);
  static const Color shareCreamCard     = Color(0xFFFFFEFA);
  static const Color shareLavenderTop   = Color(0xFFEDE6FA);
  static const Color shareLavenderBottom = Color(0xFFDCD0F4);
  static const Color shareLavenderCard  = Color(0xFFFDFBFF);
  static const Color shareSageTop       = Color(0xFFE6F0E7);
  static const Color shareSageBottom    = Color(0xFFD0E3D2);
  static const Color shareSageCard      = Color(0xFFFCFFFC);

  static const Color stripBlushBg       = Color(0xFFFBE4EA);
  static const Color stripCreamBorder   = Color(0xFFE5D7B8);
  static const Color stripLavenderBg    = Color(0xFFECE5FA);
  static const Color stripSageBg        = Color(0xFFE5F0E6);
  static const Color stripMidnightBg    = Color(0xFF241B2B);

  static const Color ticketLavenderEnd  = Color(0xFFEBE2F8);
  static const Color libraryCreamEnd    = Color(0xFFEDE3CE);
  static const Color libraryPaperBg     = Color(0xFFFFFEF8);
  static const Color libraryPaperBorder = Color(0xFFDCCBA8);
  static const Color libraryRuleLine    = Color(0xFFEAE0C8);

  // ── Media Surfaces, Feedback & Battle VFX ─────────────────────
  static const Color toastErrorLight    = Color(0xFFFFF0F2);
  static const Color toastErrorDark     = Color(0xFF3E1F29);
  static const Color videoSurfaceBg     = Color(0xFF1E1A22);
  static const Color mixtapeBlushStart  = Color(0xFFFDEAF0);
  static const Color mixtapeBodyDark    = Color(0xFF392844);
  static const Color mixtapeWindowDark  = Color(0xFF23182B);
  static const Color pinboardLightBg    = Color(0xFFFDF8EE);
  static const Color pinboardDarkBg     = Color(0xFF281F30);
  static const Color battleCritText     = Color(0xFFB87A00);
  static const List<Color> confettiColors = [
    Color(0xFFF3B5C8),
    Color(0xFFCBB2E8),
    Color(0xFFA8D5BA),
    Color(0xFFF6D365),
    Color(0xFFA7D3F5),
  ];
}

/// Brightness-aware semantic palette so light & dark mode both keep WCAG AA
/// contrast without scattering `Theme.of(context).brightness` checks.
class DaeriColorScheme {
  const DaeriColorScheme({
    required this.isDark,
    required this.scaffoldBg,
    required this.cardBg,
    required this.surfaceAlt,
    required this.divider,
    required this.textPrimary,
    required this.textSecondary,
    required this.textHint,
    required this.pixelBorder,
    required this.pixelButtonBorder,
    required this.pixelShadow,
    required this.pixelBarBg,
    required this.roseText,
    required this.lavenderText,
    required this.sageText,
    required this.skyText,
    required this.goldText,
  });

  final bool isDark;
  final Color scaffoldBg;
  final Color cardBg;
  final Color surfaceAlt;
  final Color divider;
  final Color textPrimary;
  final Color textSecondary;
  final Color textHint;
  final Color pixelBorder;
  final Color pixelButtonBorder;
  final Color pixelShadow;
  final Color pixelBarBg;
  final Color roseText;
  final Color lavenderText;
  final Color sageText;
  final Color skyText;
  final Color goldText;

  static const DaeriColorScheme light = DaeriColorScheme(
    isDark: false,
    scaffoldBg: AppColors.scaffoldBg,
    cardBg: AppColors.cardBg,
    surfaceAlt: AppColors.cream,
    divider: AppColors.divider,
    textPrimary: AppColors.textPrimary,
    textSecondary: AppColors.textSecondary,
    textHint: AppColors.textHint,
    pixelBorder: AppColors.pixelBorder,
    pixelButtonBorder: AppColors.pixelButtonBorder,
    pixelShadow: AppColors.pixelShadow,
    pixelBarBg: AppColors.pixelBarBg,
    roseText: AppColors.roseDark,
    lavenderText: AppColors.lavenderDark,
    sageText: AppColors.sageDark,
    skyText: AppColors.skyDark,
    goldText: AppColors.starGoldDeep,
  );

  static const DaeriColorScheme dark = DaeriColorScheme(
    isDark: true,
    scaffoldBg: AppColors.darkBg,
    cardBg: AppColors.darkCard,
    surfaceAlt: AppColors.darkSurfaceAlt,
    divider: AppColors.darkDivider,
    textPrimary: AppColors.darkText,
    textSecondary: AppColors.darkTextSub,
    textHint: AppColors.darkTextHint,
    pixelBorder: AppColors.darkPixelBorder,
    pixelButtonBorder: AppColors.darkPixelBtnBorder,
    pixelShadow: AppColors.darkPixelShadow,
    pixelBarBg: AppColors.darkPixelBarBg,
    roseText: AppColors.darkRoseText,
    lavenderText: AppColors.darkLavenderText,
    sageText: AppColors.darkSageText,
    skyText: AppColors.darkSkyText,
    goldText: AppColors.darkGoldText,
  );

  static DaeriColorScheme of(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark ? dark : light;
  }
}

extension DaeriThemeContext on BuildContext {
  DaeriColorScheme get daeriColors => DaeriColorScheme.of(this);
  bool get isDark => Theme.of(this).brightness == Brightness.dark;
}
