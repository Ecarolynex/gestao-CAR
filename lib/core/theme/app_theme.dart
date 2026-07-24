import 'package:flutter/material.dart';

class AppTheme {
  AppTheme._();

  /// Controla o tema ativo do app (claro / escuro / automático do sistema).
  /// É ouvido pelo MaterialApp em main.dart via ValueListenableBuilder,
  /// então basta atualizar o .value de qualquer tela para trocar o tema.
  static final ValueNotifier<ThemeMode> modoTema = ValueNotifier(ThemeMode.system);

  // Paleta azul petróleo (teal-blue escuro, não o azul comum de antes)
  static const Color corPrimaria = Color(0xFF0E4C5C); // azul petróleo
  static const Color corPrimariaClara = Color(0xFF3E8496);
  static const Color corSecundaria = Color(0xFF072B34); // petróleo bem escuro
  static const Color corSucesso = Color(0xFF2E7D32);
  static const Color corAlerta = Color(0xFFF9A825);
  static const Color corErro = Color(0xFFC62828);

  static const Color _pretoFundo = Color(0xFF0A0E14);
  static const Color _pretoSuperficie = Color(0xFF141A24);
  static const Color _pretoCard = Color(0xFF1B222E);

  static ThemeData get light {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: corPrimaria,
      primary: corPrimaria,
      secondary: corSecundaria,
      brightness: Brightness.light,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: const Color(0xFFF5F6FA),
      appBarTheme: const AppBarTheme(
        backgroundColor: corPrimaria,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        elevation: 1,
        color: Colors.white,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: corSecundaria,
        foregroundColor: Colors.white,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: corPrimaria,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }

  static ThemeData get dark {
    final colorScheme = ColorScheme.fromSeed(
      seedColor: corPrimariaClara,
      primary: corPrimariaClara,
      secondary: corPrimaria,
      brightness: Brightness.dark,
      surface: _pretoSuperficie,
    );

    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      colorScheme: colorScheme,
      scaffoldBackgroundColor: _pretoFundo,
      appBarTheme: const AppBarTheme(
        backgroundColor: _pretoSuperficie,
        foregroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
      ),
      cardTheme: CardThemeData(
        elevation: 0,
        color: _pretoCard,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      ),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: corPrimariaClara,
        foregroundColor: Colors.black,
      ),
      inputDecorationTheme: InputDecorationTheme(
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        filled: true,
        fillColor: _pretoCard,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: corPrimariaClara,
          foregroundColor: Colors.black,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
    );
  }
}
