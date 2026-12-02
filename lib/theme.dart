/// Style « Noël » : vert sapin, crème, rouge et doré, neige et boules qui se balancent.
/// Un seul thème, le même quel que soit le réglage du téléphone.
library;

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

@immutable
class Palette extends ThemeExtension<Palette> {
  const Palette({
    required this.bg,
    required this.surface,
    required this.sunk,
    required this.ink,
    required this.muted,
    required this.line,
    required this.meRow,
    required this.sel,
    required this.todayCol,
    required this.ent,
    required this.eco,
    required this.cge,
    required this.tt,
    required this.fer,
  });

  // Couleurs de l'univers.
  static const night = Color(0xFF0E3B2C); // vert sapin
  static const nightDeep = Color(0xFF082519); // vert nuit
  static const plum = Color(0xFF13452F);
  static const pine = Color(0xFF2E6B4F); // filets et bordures
  static const cream = Color(0xFFFFF4E2);
  static const creamDim = Color(0xFFEFE3CB);
  static const cocoa = Color(0xFF141413); // texte sur crème
  static const red = Color(0xFFD93A2B);
  static const redDeep = Color(0xFFC8321F);
  static const gold = Color(0xFFF2B544);
  static const mint = Color(0xFF4CAF7A);

  // Noms historiques, reliés aux couleurs de Noël (utilisés par les jeux).
  static const pink = red;
  static const orange = Color(0xFFE8833A);
  static const yellow = gold;
  static const cyan = Color(0xFF7FD1A5);
  static const violet = Color(0xFFB9A6F2);
  static const paper = cream;
  static const paperInk = Color(0xFF2A1A0E);

  /// Accent des badges (jour courant, toute l'équipe au bureau…).
  static const accent = gold;
  static const accentInk = night;
  static const navy = night;

  final Color bg, surface, sunk, ink, muted, line, meRow, sel, todayCol;
  final Color ent, eco, cge, tt, fer;

  static const noel = Palette(
    bg: night,
    surface: nightDeep,
    sunk: plum,
    ink: cream,
    muted: Color(0xFFCFC4AE),
    line: pine,
    meRow: Color(0x26F2B544),
    sel: cream,
    todayCol: Color(0x14FFF4E2),
    ent: mint,
    eco: gold,
    cge: red,
    tt: cream,
    fer: red,
  );

  // Les anciens noms pointent vers le même thème.
  static const light = noel;
  static const dark = noel;
  static const vice = noel;

  /// Couleur d'un statut du planning.
  Color status(String code) => switch (code) {
        'E' => ent,
        'S' || 'X' || 'C' => eco,
        'K' => cge,
        't' || 'T' => tt,
        'F' => fer,
        _ => Colors.transparent,
      };

  @override
  Palette copyWith() => this;

  @override
  Palette lerp(ThemeExtension<Palette>? other, double t) => t < .5 ? this : (other as Palette? ?? this);
}

extension PaletteX on BuildContext {
  Palette get pal => Theme.of(this).extension<Palette>()!;
}

/// Titres : lettres rondes et grasses.
TextStyle display(double size, {FontWeight weight = FontWeight.w400, Color? color}) =>
    GoogleFonts.bagelFatOne(fontSize: size, color: color, height: 1.05);

/// Petite phrase mise en avant (ancienne écriture néon), en doré.
TextStyle neon(double size, {Color color = Palette.gold}) => GoogleFonts.bagelFatOne(fontSize: size * .8, color: color, height: 1.1);

/// Petit libellé en capitales espacées.
TextStyle label(double size, {Color color = Palette.gold}) =>
    GoogleFonts.dmSans(fontSize: size, fontWeight: FontWeight.w700, letterSpacing: size * .08, color: color);

ThemeData buildTheme([Brightness _ = Brightness.dark]) {
  const p = Palette.noel;
  final base = ThemeData(
    brightness: Brightness.dark,
    useMaterial3: true,
    colorScheme: ColorScheme.fromSeed(
      seedColor: Palette.red,
      brightness: Brightness.dark,
      surface: p.surface,
      primary: Palette.gold,
      onPrimary: Palette.night,
      secondary: Palette.red,
    ),
    scaffoldBackgroundColor: p.bg,
    extensions: const [p],
  );
  return base.copyWith(
    textTheme: GoogleFonts.dmSansTextTheme(base.textTheme).apply(bodyColor: p.ink, displayColor: p.ink),
    dividerColor: p.line,
    tooltipTheme: TooltipThemeData(
      decoration: BoxDecoration(color: Palette.cream, borderRadius: BorderRadius.circular(8)),
      textStyle: const TextStyle(color: Palette.cocoa, fontSize: 12.5),
      waitDuration: const Duration(milliseconds: 250),
    ),
    snackBarTheme: const SnackBarThemeData(
      behavior: SnackBarBehavior.floating,
      backgroundColor: Palette.cream,
      contentTextStyle: TextStyle(color: Palette.cocoa, fontWeight: FontWeight.w700),
      width: 420,
    ),
    chipTheme: ChipThemeData(
      backgroundColor: p.surface,
      selectedColor: Palette.plum,
      side: BorderSide(color: p.line),
      labelStyle: TextStyle(color: p.ink, fontWeight: FontWeight.w600),
    ),
  );
}
