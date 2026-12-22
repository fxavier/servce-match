import 'package:flutter/material.dart';

/// Tipografia do web (`theme.css`): Archivo nos títulos, Instrument Sans no
/// texto, IBM Plex Mono em eyebrows, referências e números tabulares.
///
/// A escala do web é fluida (`clamp()`/`vw`); aqui fixa-se o valor móvel
/// dentro de cada intervalo. O `TextScaler` do sistema aplica-se por cima —
/// nenhum widget deve fixar altura a texto.
abstract final class AppFonts {
  static const display = 'Archivo';
  static const sans = 'InstrumentSans';
  static const mono = 'IBMPlexMono';
}

abstract final class AppTypography {
  static const double _h1 = 30; // clamp(2rem, …, 3.25rem)
  static const double _h2 = 23; // clamp(1.5rem, …, 2rem)
  static const double _cardTitle = 18; // 1.125rem
  static const double _body = 16; // 1rem
  static const double _caption = 14; // .875rem
  static const double _eyebrow = 12; // .75rem

  static const _tabular = [FontFeature.tabularFigures()];

  static TextTheme textTheme(Color foreground, Color muted) => TextTheme(
    displaySmall: _display(_h1, FontWeight.w800, -0.02, 1.1, foreground),
    headlineMedium: _display(_h1, FontWeight.w700, -0.02, 1.1, foreground),
    headlineSmall: _display(_h2, FontWeight.w700, -0.015, 1.15, foreground),
    titleLarge: _display(_cardTitle, FontWeight.w600, -0.01, 1.3, foreground),
    titleMedium: _sans(_body, FontWeight.w600, 1.4, foreground),
    titleSmall: _sans(_caption, FontWeight.w500, 1.4, foreground),
    bodyLarge: _sans(_body, FontWeight.w400, 1.5, foreground),
    bodyMedium: _sans(_body, FontWeight.w400, 1.5, foreground),
    bodySmall: _sans(_caption, FontWeight.w400, 1.5, muted),
    labelLarge: _sans(_body, FontWeight.w500, 1.25, foreground),
    labelMedium: _sans(_caption, FontWeight.w500, 1.25, foreground),
    labelSmall: eyebrow(muted),
  );

  /// `.eyebrow`: mono, maiúsculas (o chamador passa o texto já em
  /// maiúsculas via `EyebrowText`), tracking 0.08em.
  static TextStyle eyebrow(Color color) => TextStyle(
    fontFamily: AppFonts.mono,
    fontSize: _eyebrow,
    fontWeight: FontWeight.w500,
    letterSpacing: _eyebrow * 0.08,
    height: 1.2,
    color: color,
  );

  /// Preços e números: Archivo 700 com algarismos tabulares (como o
  /// `font-display tabular-nums` dos cartões do web).
  static TextStyle money(Color color, {bool large = false}) => TextStyle(
    fontFamily: AppFonts.display,
    fontSize: large ? _h2 : _cardTitle,
    fontWeight: FontWeight.w700,
    height: 1.2,
    fontFeatures: _tabular,
    color: color,
  );

  /// Referências (ex. `REF <correlationId>`) em mono.
  static TextStyle reference(Color color) => eyebrow(color);

  static TextStyle _display(
    double size,
    FontWeight weight,
    double trackingEm,
    double height,
    Color color,
  ) => TextStyle(
    fontFamily: AppFonts.display,
    fontSize: size,
    fontWeight: weight,
    letterSpacing: size * trackingEm,
    height: height,
    color: color,
  );

  static TextStyle _sans(
    double size,
    FontWeight weight,
    double height,
    Color color,
  ) => TextStyle(
    fontFamily: AppFonts.sans,
    fontSize: size,
    fontWeight: weight,
    height: height,
    color: color,
  );
}
