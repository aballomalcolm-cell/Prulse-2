import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Un thème complet de Prulse : toutes les couleurs que lisent les composants.
/// Les 8 thèmes (Rétro, Cyber, Neo Nature, Chromatic, Clair, Sombre, Système,
/// Personnalisé) donnent chacun une instance de cette classe.
class PTheme {
  const PTheme({
    required this.id,
    required this.brightness,
    required this.paper,
    required this.card,
    required this.ink,
    required this.muted,
    required this.sun,
    required this.sunset,
    required this.sunsetText,
    required this.leaf,
    required this.deep,
    required this.pastel,
    required this.navBg,
    required this.navFg,
    required this.line,
  });

  final String id;
  final Brightness brightness;

  /// Fond de l'écran.
  final Color paper;

  /// Fond des cartes et panneaux.
  final Color card;

  /// Texte principal.
  final Color ink;

  /// Texte secondaire.
  final Color muted;

  /// Accent clair (ambre).
  final Color sun;

  /// Accent fort (orange).
  final Color sunset;

  /// L'accent fort quand on l'utilise comme texte (contraste garanti).
  final Color sunsetText;

  /// Vert : succès, personnes reliées.
  final Color leaf;

  /// Bleu profond ou indigo : PRISME, IA.
  final Color deep;

  /// Couleur douce, pour les fonds d'illustration.
  final Color pastel;

  /// Barre de navigation.
  final Color navBg;
  final Color navFg;

  /// Traits et bordures.
  final Color line;

  static const PTheme retro = PTheme(
    id: 'retro',
    brightness: Brightness.light,
    paper: Color(0xFFFFF3DC),
    card: Color(0xFFFFFAF0),
    ink: Color(0xFF2B1A12),
    muted: Color(0xFF5A4030),
    sun: Color(0xFFF7A823),
    sunset: Color(0xFFF26B2E),
    sunsetText: Color(0xFFB03A10),
    leaf: Color(0xFF1A7F65),
    deep: Color(0xFF3F3C9C),
    pastel: Color(0xFFF6BFCB),
    navBg: Color(0xFF16224F),
    navFg: Color(0xFFFFF3DC),
    line: Color(0xFF2B1A12),
  );

  static const PTheme cyber = PTheme(
    id: 'cyber',
    brightness: Brightness.dark,
    paper: Color(0xFF0E1530),
    card: Color(0xFF17214A),
    ink: Color(0xFFEAF2FF),
    muted: Color(0xFFB4C2E8),
    sun: Color(0xFF35C8E0),
    sunset: Color(0xFF4D8DFF),
    sunsetText: Color(0xFF8DBBFF),
    leaf: Color(0xFF3DDC97),
    deep: Color(0xFF8E88FF),
    pastel: Color(0xFF5B6BA8),
    navBg: Color(0xFF080D22),
    navFg: Color(0xFFEAF2FF),
    line: Color(0xFF5B6BA8),
  );

  static const PTheme nature = PTheme(
    id: 'nature',
    brightness: Brightness.light,
    paper: Color(0xFFEEF3E6),
    card: Color(0xFFF9FBF4),
    ink: Color(0xFF1F2A22),
    muted: Color(0xFF465649),
    sun: Color(0xFFB7D58A),
    sunset: Color(0xFF17805F),
    sunsetText: Color(0xFF116049),
    leaf: Color(0xFF2F7D4F),
    deep: Color(0xFF2C5E57),
    pastel: Color(0xFFD7E8CF),
    navBg: Color(0xFF1F3A32),
    navFg: Color(0xFFEEF3E6),
    line: Color(0xFF1F2A22),
  );

  static const PTheme chromatic = PTheme(
    id: 'chromatic',
    brightness: Brightness.light,
    paper: Color(0xFFFBEFF5),
    card: Color(0xFFFFF8FB),
    ink: Color(0xFF2A2250),
    muted: Color(0xFF574E7C),
    sun: Color(0xFFF7B6C8),
    sunset: Color(0xFF5D5FEF),
    sunsetText: Color(0xFF3A3BB0),
    leaf: Color(0xFF1F8F86),
    deep: Color(0xFF3A3A8F),
    pastel: Color(0xFFC9C6F7),
    navBg: Color(0xFF2A2250),
    navFg: Color(0xFFFBEFF5),
    line: Color(0xFF2A2250),
  );

  static const PTheme light = PTheme(
    id: 'light',
    brightness: Brightness.light,
    paper: Color(0xFFF7F8FA),
    card: Color(0xFFFFFFFF),
    ink: Color(0xFF15202B),
    muted: Color(0xFF4F5B69),
    sun: Color(0xFFFFC83D),
    sunset: Color(0xFF2F6FED),
    sunsetText: Color(0xFF1D4FBF),
    leaf: Color(0xFF167A4E),
    deep: Color(0xFF3F3C9C),
    pastel: Color(0xFFD9E3FF),
    navBg: Color(0xFF15202B),
    navFg: Color(0xFFF7F8FA),
    line: Color(0xFFAEB8C6),
  );

  static const PTheme dark = PTheme(
    id: 'dark',
    brightness: Brightness.dark,
    paper: Color(0xFF12111F),
    card: Color(0xFF1D1B31),
    ink: Color(0xFFF1EDE4),
    muted: Color(0xFFB9B3CB),
    sun: Color(0xFFF7B544),
    sunset: Color(0xFFFF8A4C),
    sunsetText: Color(0xFFFFA776),
    leaf: Color(0xFF4CC9A0),
    deep: Color(0xFF8B86F5),
    pastel: Color(0xFF4A4570),
    navBg: Color(0xFF0B0A16),
    navFg: Color(0xFFF1EDE4),
    line: Color(0xFF5A5485),
  );

  /// Les thèmes qui ont leurs propres couleurs.
  static const List<PTheme> presets = <PTheme>[
    retro,
    cyber,
    nature,
    chromatic,
    light,
    dark,
  ];

  /// Les identifiants proposés dans l'écran Apparence, dans l'ordre.
  static const List<String> ids = <String>[
    'retro',
    'cyber',
    'nature',
    'chromatic',
    'light',
    'dark',
    'system',
    'custom',
  ];

  /// Le thème actuellement affiché (lu par tous les composants).
  static PTheme current = retro;

  /// Change à chaque changement de thème, pour redessiner les dessins.
  static int stamp = 0;

  /// Choisit le thème selon le réglage. [system] est le mode clair/sombre du téléphone.
  static PTheme resolve({
    required String id,
    required Brightness system,
    int customAccent = 0xFFF26B2E,
    bool customDark = false,
  }) {
    switch (id) {
      case 'system':
        return system == Brightness.dark ? dark : light;
      case 'custom':
        return custom(Color(customAccent), customDark);
      default:
        for (final PTheme t in presets) {
          if (t.id == id) {
            return t;
          }
        }
        return retro;
    }
  }

  /// Un thème fabriqué à partir d'une couleur d'accent. Le texte coloré est
  /// éclairci ou assombri jusqu'à rester lisible (contraste d'au moins 4,5).
  static PTheme custom(Color accent, bool darkBackground) {
    final PTheme base = darkBackground ? dark : light;
    return PTheme(
      id: 'custom',
      brightness: base.brightness,
      paper: base.paper,
      card: base.card,
      ink: base.ink,
      muted: base.muted,
      sun: shade(accent, darkBackground ? 0.10 : 0.18),
      sunset: accent,
      sunsetText: ensureContrast(
        accent,
        <Color>[base.paper, base.card],
        4.5,
        lighten: darkBackground,
      ),
      leaf: base.leaf,
      deep: base.deep,
      pastel: Color.alphaBlend(accent.withOpacity(0.22), base.paper),
      navBg: base.navBg,
      navFg: base.navFg,
      line: base.line,
    );
  }
}

/// Les couleurs du thème actuel. Chaque lecture donne la couleur du thème choisi.
class PColors {
  static Color get paper => PTheme.current.paper;
  static Color get card => PTheme.current.card;
  static Color get ink => PTheme.current.ink;
  static Color get muted => PTheme.current.muted;
  static Color get sun => PTheme.current.sun;
  static Color get sunset => PTheme.current.sunset;
  static Color get sunsetText => PTheme.current.sunsetText;
  static Color get leaf => PTheme.current.leaf;
  static Color get deep => PTheme.current.deep;
  static Color get pastel => PTheme.current.pastel;
  static Color get line => PTheme.current.line;
}

/// Rapport de contraste entre deux couleurs (de 1 à 21). Le texte courant
/// demande au moins 4,5.
double contrastRatio(Color a, Color b) {
  final double la = a.computeLuminance();
  final double lb = b.computeLuminance();
  final double hi = math.max(la, lb);
  final double lo = math.min(la, lb);
  return (hi + 0.05) / (lo + 0.05);
}

const Color _darkText = Color(0xFF1A1208);
const Color _lightText = Color(0xFFFFFFFF);

/// La couleur de texte la plus lisible sur un fond donné.
Color readableOn(Color background) {
  return contrastRatio(background, _darkText) >=
          contrastRatio(background, _lightText)
      ? _darkText
      : _lightText;
}

/// Éclaircit (montant positif) ou assombrit (négatif) une couleur.
Color shade(Color color, double amount) {
  final HSLColor hsl = HSLColor.fromColor(color);
  final double lightness = math.max(0.0, math.min(1.0, hsl.lightness + amount));
  return hsl.withLightness(lightness).toColor();
}

/// Rend [color] lisible sur tous les fonds de [backgrounds] (contraste minimum).
Color ensureContrast(
  Color color,
  List<Color> backgrounds,
  double minimum, {
  required bool lighten,
}) {
  Color current = color;
  for (int i = 0; i < 40; i++) {
    bool good = true;
    for (final Color background in backgrounds) {
      if (contrastRatio(current, background) < minimum) {
        good = false;
      }
    }
    if (good) {
      return current;
    }
    current = shade(current, lighten ? 0.03 : -0.03);
  }
  return current;
}

/// Le style des gros titres de chaque écran.
TextStyle get kTitle => TextStyle(
      fontSize: 32,
      height: 1.15,
      fontWeight: FontWeight.w900,
      fontStyle: FontStyle.italic,
      color: PColors.ink,
    );

ThemeData prulseTheme() {
  final PTheme t = PTheme.current;
  final ColorScheme scheme = ColorScheme.fromSeed(
    seedColor: t.sunset,
    brightness: t.brightness,
  ).copyWith(
    primary: t.sunset,
    onPrimary: readableOn(t.sunset),
    secondary: t.leaf,
    surface: t.paper,
    onSurface: t.ink,
  );

  final ThemeData base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    scaffoldBackgroundColor: t.paper,
  );

  return base.copyWith(
    textTheme: base.textTheme.apply(
      bodyColor: t.ink,
      displayColor: t.ink,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: t.navBg,
      indicatorColor: t.sun,
      height: 72,
      labelTextStyle: WidgetStatePropertyAll<TextStyle>(
        TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: t.navFg,
        ),
      ),
      iconTheme: WidgetStateProperty.resolveWith<IconThemeData>(
        (Set<WidgetState> states) {
          final bool selected = states.contains(WidgetState.selected);
          return IconThemeData(
            color: selected ? readableOn(t.sun) : t.navFg,
            size: 24,
          );
        },
      ),
    ),
  );
}
