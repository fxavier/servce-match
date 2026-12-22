import 'package:flutter/material.dart';

/// Tokens de desenho do ServiMatch — **cópia literal** de
/// `web/site/src/styles/theme.css`. É o único ficheiro da app com cores em
/// hexadecimal; widgets leem daqui (via `AppColors.of(context)` ou do
/// `ColorScheme`), nunca escrevem `Color(0x…)`.
abstract final class AppPalette {
  // Navy — confiança / estrutura / profundidade
  static const navy950 = Color(0xFF050C1C);
  static const navy900 = Color(0xFF0B1830);
  static const navy800 = Color(0xFF13233F);
  static const navy700 = Color(0xFF1D3357);
  static const navy600 = Color(0xFF2A4573);
  static const navy300 = Color(0xFF8FA6C9);
  static const navy100 = Color(0xFFDBE5F3);

  // Orange — energia / ação
  static const orange600 = Color(0xFFE85D04);
  static const orange500 = Color(0xFFFF6A00);
  static const orange400 = Color(0xFFFF8B33);
  static const orange300 = Color(0xFFFFB25C);

  // Signal / cyan — navegação / rastreio
  static const signal500 = Color(0xFF3EC5F0);
  static const signal400 = Color(0xFF6FD6F7);

  // Mist — neutros de estrutura em claro
  static const mist50 = Color(0xFFF7FAFD);
  static const mist100 = Color(0xFFEEF3F9);
  static const mist200 = Color(0xFFDFE8F2);

  // Estado / utilitários
  static const whatsapp = Color(0xFF25D366);
  static const success = Color(0xFF10B981);
  static const white = Color(0xFFFFFFFF);

  // Semânticos que no web não vêm da paleta base.
  static const darkForeground = Color(0xFFE9EFFA);
  static const darkMuted = Color(0xFF9DB0CC);
  static const darkLine = Color(0x14FFFFFF); // rgb(255 255 255 / 8%)
  static const darkWhatsappFg = Color(0xFF7BF0A8);
  static const lightMuted = Color(0xFF52657F);
  static const lightLine = Color(0xFFE3EAF3);
  static const lightWhatsappFg = Color(0xFF128C4A);

  // Sombra do cartão em claro: rgb(11 24 48 / 4%|12%|6%|16%).
  static const shadow4 = Color(0x0A0B1830);
  static const shadow6 = Color(0x0F0B1830);
  static const shadow12 = Color(0x1F0B1830);
  static const shadow16 = Color(0x290B1830);

  // Véu de modais (navy-950 / 60%).
  static const scrim = Color(0x99050C1C);
  static const transparent = Color(0x00000000);
}

/// Raios (`--radius-*`). Botões e chips usam pílula (`StadiumBorder`).
abstract final class AppRadii {
  static const double sm = 8;
  static const double md = 14;
  static const double lg = 20;
  static const double xl = 28;

  static const BorderRadius smAll = BorderRadius.all(Radius.circular(sm));
  static const BorderRadius mdAll = BorderRadius.all(Radius.circular(md));
  static const BorderRadius lgAll = BorderRadius.all(Radius.circular(lg));
  static const BorderRadius xlTop = BorderRadius.vertical(
    top: Radius.circular(xl),
  );
}

/// Espaçamento (escala de 4 dp) e medidas de componente.
abstract final class AppSpacing {
  static const double xxs = 2;
  static const double xs = 4;
  static const double sm = 8;
  static const double md = 12;
  static const double lg = 16;
  static const double card = 20; // `p-5` do web
  static const double xl = 24;
  static const double xxl = 32;
  static const double xxxl = 48;
}

abstract final class AppSizes {
  /// Alvo de toque mínimo (Material / WCAG 2.5.5).
  static const double touchTarget = 48;
  static const double buttonHeight = 52; // `size="lg"` do web
  static const double iconSm = 18;
  static const double icon = 24;
  static const double iconLg = 32;
  static const double spinner = 18;
  static const double spinnerStroke = 2;
  static const double stepperBar = 4;
  static const double lineWidth = 1;
  static const double focusWidth = 1.5;
  static const double contentMaxWidth = 560;
}

/// Movimento (`--duration-*`, `--ease-out`). Com `disableAnimations` do
/// sistema, [of] devolve zero — o equivalente a `prefers-reduced-motion`.
abstract final class AppMotion {
  static const Duration micro = Duration(milliseconds: 180);
  static const Duration transition = Duration(milliseconds: 320);
  static const Duration pulse = Duration(milliseconds: 1200);
  static const Curve easeOut = Cubic(0.22, 1, 0.36, 1);

  static Duration of(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Tons de estado (`Badge.tsx`). `warning` é laranja, como no web.
enum AppTone { neutral, accent, signal, success, warning, whatsapp }

/// Cores semânticas por tema que o `ColorScheme` não modela — `surface-2`,
/// `line`, sombras, gradiente do CTA e pares de tom (fundo/borda/texto).
///
/// Contraste (decisão aprovada no plano, `mobile/docs/ui-refresh-plan.md`
/// §5.1): o texto sobre laranja é navy-950 (o branco do web dá 2.3–3.5:1) e,
/// no tema claro, o texto dos tons é navy-900 sobre fundo tonal — a cor fica
/// no fundo, na borda e no ícone. `test/core/theme/contrast_test.dart`
/// garante AA.
@immutable
class AppColors extends ThemeExtension<AppColors> {
  const AppColors({
    required this.background,
    required this.foreground,
    required this.muted,
    required this.surface,
    required this.surface2,
    required this.line,
    required this.accent,
    required this.onAccent,
    required this.errorText,
    required this.cardShadow,
    required this.cardShadowHover,
    required this.isDark,
  });

  final Color background;
  final Color foreground;
  final Color muted;
  final Color surface;
  final Color surface2;
  final Color line;
  final Color accent;
  final Color onAccent;

  /// Texto de erro em formulários e estados de erro (laranja = semântica de
  /// erro do produto; o web não usa vermelho).
  final Color errorText;
  final List<BoxShadow> cardShadow;
  final List<BoxShadow> cardShadowHover;
  final bool isDark;

  /// Gradiente do CTA primário (`from-orange-600 to-orange-400`).
  LinearGradient get accentGradient => const LinearGradient(
    colors: [AppPalette.orange600, AppPalette.orange400],
  );

  /// Cor base de um tom (fundo a 12%, borda a 30%, ícones).
  Color toneBase(AppTone tone) => switch (tone) {
    AppTone.neutral => muted,
    AppTone.accent || AppTone.warning => AppPalette.orange500,
    AppTone.signal => AppPalette.signal500,
    AppTone.success => AppPalette.success,
    AppTone.whatsapp => AppPalette.whatsapp,
  };

  Color toneBackground(AppTone tone) => tone == AppTone.neutral
      ? surface2
      : Color.alphaBlend(toneBase(tone).withValues(alpha: 0.12), surface);

  Color toneBorder(AppTone tone) =>
      tone == AppTone.neutral ? line : toneBase(tone).withValues(alpha: 0.3);

  Color toneText(AppTone tone) {
    if (tone == AppTone.neutral) return muted;
    if (!isDark) return AppPalette.navy900;
    return switch (tone) {
      AppTone.accent || AppTone.warning => AppPalette.orange400,
      AppTone.signal => AppPalette.signal500,
      AppTone.success => AppPalette.success,
      AppTone.whatsapp => AppPalette.darkWhatsappFg,
      AppTone.neutral => muted,
    };
  }

  static const dark = AppColors(
    background: AppPalette.navy950,
    foreground: AppPalette.darkForeground,
    muted: AppPalette.darkMuted,
    surface: AppPalette.navy900,
    surface2: AppPalette.navy800,
    line: AppPalette.darkLine,
    accent: AppPalette.orange500,
    onAccent: AppPalette.navy950,
    errorText: AppPalette.orange400,
    cardShadow: [],
    cardShadowHover: [],
    isDark: true,
  );

  static const light = AppColors(
    background: AppPalette.mist50,
    foreground: AppPalette.navy900,
    muted: AppPalette.lightMuted,
    surface: AppPalette.white,
    surface2: AppPalette.mist100,
    line: AppPalette.lightLine,
    accent: AppPalette.orange500,
    onAccent: AppPalette.navy950,
    errorText: AppPalette.navy900,
    cardShadow: [
      BoxShadow(color: AppPalette.shadow4, offset: Offset(0, 1), blurRadius: 2),
      BoxShadow(
        color: AppPalette.shadow12,
        offset: Offset(0, 12),
        blurRadius: 32,
        spreadRadius: -12,
      ),
    ],
    cardShadowHover: [
      BoxShadow(color: AppPalette.shadow6, offset: Offset(0, 2), blurRadius: 4),
      BoxShadow(
        color: AppPalette.shadow16,
        offset: Offset(0, 20),
        blurRadius: 48,
        spreadRadius: -16,
      ),
    ],
    isDark: false,
  );

  static AppColors of(BuildContext context) =>
      Theme.of(context).extension<AppColors>()!;

  @override
  AppColors copyWith() => this;

  @override
  AppColors lerp(AppColors? other, double t) =>
      other == null || t < 0.5 ? this : other;
}
