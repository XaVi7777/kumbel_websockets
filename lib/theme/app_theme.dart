import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Тема приложения — централизованное управление стилями.
///
/// Все цвета, шрифты и стили определены здесь, чтобы:
/// 1. Легко менять внешний вид всего приложения
/// 2. Обеспечить консистентность дизайна
/// 3. Упростить поддержку тёмной/светлой темы
class AppTheme {
  // === ЦВЕТА ===

  /// Основной фон приложения — глубокий тёмный
  static const Color background = Color(0xFF0D1117);

  /// Фон для карточек — чуть светлее основного
  static const Color cardBackground = Color(0xFF161B22);

  /// Фон для поверхностей (второстепенные карточки, списки)
  static const Color surface = Color(0xFF21262D);

  /// Цвет для рамок и разделителей
  static const Color border = Color(0xFF30363D);

  /// Основной текст — почти белый
  static const Color textPrimary = Color(0xFFE6EDF3);

  /// Второстепенный текст — приглушённый
  static const Color textSecondary = Color(0xFF8B949E);

  /// Цвет роста (зелёный) — для положительных изменений цены
  static const Color bullish = Color(0xFF3FB68B);

  /// Цвет падения (красный) — для отрицательных изменений цены
  static const Color bearish = Color(0xFFFF6B6B);

  /// Акцентный цвет — яркий синий для интерактивных элементов
  static const Color accent = Color(0xFF58A6FF);

  /// Жёлтый — для предупреждений и статуса "подключение"
  static const Color warning = Color(0xFFF0B232);

  // === ГРАДИЕНТЫ ===

  /// Градиент для заголовка (AppBar)
  static const LinearGradient headerGradient = LinearGradient(
    colors: [Color(0xFF0D1117), Color(0xFF161B22)],
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
  );

  /// Градиент для кнопки "Купить" (зелёный)
  static const LinearGradient bullishGradient = LinearGradient(
    colors: [Color(0xFF3FB68B), Color(0xFF2EA872)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  /// Градиент для кнопки "Продать" (красный)
  static const LinearGradient bearishGradient = LinearGradient(
    colors: [Color(0xFFFF6B6B), Color(0xFFEE5A5A)],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  // === ТЕМА MATERIAL ===

  /// Полная тема MaterialApp.
  ///
  /// ThemeData — это объект, который описывает визуальный стиль
  /// всех стандартных Material-виджетов в приложении.
  static ThemeData get darkTheme {
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.dark,
      scaffoldBackgroundColor: background,
      // Используем Google Fonts — шрифт Inter для чистого современного вида
      textTheme: GoogleFonts.interTextTheme(ThemeData.dark().textTheme),
      colorScheme: const ColorScheme.dark(
        surface: cardBackground,
        primary: accent,
        secondary: bullish,
        error: bearish,
      ),
      // Настройка AppBar
      appBarTheme: AppBarTheme(
        backgroundColor: background,
        elevation: 0,
        centerTitle: true,
        titleTextStyle: GoogleFonts.inter(
          fontSize: 18,
          fontWeight: FontWeight.w600,
          color: textPrimary,
        ),
      ),
      // Настройка карточек
      cardTheme: CardThemeData(
        color: cardBackground,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: border, width: 0.5),
        ),
      ),
    );
  }

  // === ВСПОМОГАТЕЛЬНЫЕ МЕТОДЫ ===

  /// Возвращает цвет в зависимости от направления цены
  static Color priceColor(bool isPositive) =>
      isPositive ? bullish : bearish;

  /// Возвращает градиент в зависимости от направления цены
  static LinearGradient priceGradient(bool isPositive) =>
      isPositive ? bullishGradient : bearishGradient;

  /// Стиль для моноширинного текста (цены, числа)
  static TextStyle monoStyle({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.w500,
    Color color = textPrimary,
  }) {
    return GoogleFonts.jetBrainsMono(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
    );
  }
}
