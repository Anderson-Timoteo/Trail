import 'package:flutter/material.dart';

/// Paleta Neighbor.
class Cores {
  static const preto = Color(0xFF0D0D0D);
  static const ciano = Color(0xFF00C6CF);
  static const petroleo = Color(0xFF068488);
  static const ardosia = Color(0xFF324B4C);

  static const superficie = Color(0xFF151A1B);
  static const superficie2 = Color(0xFF1C2425);
  static const texto = Color(0xFFEAF2F2);
  static const textoSuave = Color(0xFF9DB0B1);

  static const feito = Color(0xFF3DDC97);
  static const parcial = Color(0xFFF2B544);
  static const naoFeito = Color(0xFFFF6B6B);
  static const academia = Color(0xFFB58CFF);
  static const prova = Color(0xFFFF5A5F);
  static const descanso = Color(0xFF5E6D6E);

  static Color categoria(String c) => switch (c) {
        'corrida' => ciano,
        'academia' => academia,
        'prova' => prova,
        _ => descanso,
      };

  static Color status(String? s) => switch (s) {
        'feito' => feito,
        'parcial' => parcial,
        'nao' => naoFeito,
        _ => descanso,
      };
}

IconData iconeCategoria(String c) => switch (c) {
      'corrida' => Icons.directions_run,
      'academia' => Icons.fitness_center,
      'prova' => Icons.emoji_events,
      _ => Icons.hotel,
    };

IconData iconeStatus(String? s) => switch (s) {
      'feito' => Icons.check_circle,
      'parcial' => Icons.timelapse,
      'nao' => Icons.cancel,
      _ => Icons.radio_button_unchecked,
    };

ThemeData temaApp() {
  final esquema = const ColorScheme.dark(
    primary: Cores.ciano,
    onPrimary: Cores.preto,
    secondary: Cores.petroleo,
    onSecondary: Colors.white,
    surface: Cores.superficie,
    onSurface: Cores.texto,
    error: Cores.naoFeito,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: esquema,
    scaffoldBackgroundColor: Cores.preto,
    appBarTheme: const AppBarTheme(
      backgroundColor: Cores.preto,
      foregroundColor: Cores.texto,
      elevation: 0,
      centerTitle: false,
    ),
    cardTheme: CardThemeData(
      color: Cores.superficie,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Cores.superficie,
      indicatorColor: Cores.petroleo,
      labelTextStyle: WidgetStateProperty.all(const TextStyle(fontSize: 12, color: Cores.texto)),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: Cores.superficie2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      labelStyle: const TextStyle(color: Cores.textoSuave),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: Cores.ciano,
        foregroundColor: Cores.preto,
        minimumSize: const Size(48, 50),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: Cores.ciano,
        minimumSize: const Size(48, 48),
        side: const BorderSide(color: Cores.ardosia),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      ),
    ),
    dividerColor: Cores.ardosia,
    chipTheme: const ChipThemeData(backgroundColor: Cores.superficie2, side: BorderSide.none),
  );
}
