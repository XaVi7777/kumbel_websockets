/// ============================================================
/// CryptoLive — учебное приложение для изучения WebSocket
/// ============================================================
///
/// Это приложение демонстрирует работу с WebSocket-протоколом
/// на примере подключения к Binance WebSocket API для получения
/// данных о криптовалютных сделках в реальном времени.
///
/// ## Структура проекта:
///
/// lib/
/// ├── main.dart                          — точка входа
/// ├── models/
/// │   ├── trade_model.dart               — модель сделки
/// │   └── ticker_model.dart              — модель тикера (24ч)
/// ├── services/
/// │   └── binance_websocket_service.dart  — WebSocket-сервис
/// ├── screens/
/// │   └── home_screen.dart               — главный экран
/// ├── widgets/
/// │   ├── price_display.dart             — анимированная цена
/// │   ├── ticker_card.dart               — карточка тикера
/// │   ├── trade_list_item.dart           — элемент списка сделок
/// │   ├── connection_indicator.dart       — индикатор подключения
/// │   ├── symbol_selector.dart           — выбор торговой пары
/// │   └── mini_chart.dart                — мини-график цены
/// └── theme/
///     └── app_theme.dart                 — тема приложения
///
/// ## Используемые пакеты:
///
/// - web_socket_channel — кроссплатформенный WebSocket-клиент
/// - intl — форматирование дат и чисел
/// - google_fonts — красивые шрифты от Google
/// - shimmer — эффект мерцания при загрузке
/// - fl_chart — графики
///
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'screens/home_screen.dart';
import 'theme/app_theme.dart';

/// Точка входа в приложение.
///
/// main() — это функция, с которой начинается выполнение
/// любого Dart-приложения. Для Flutter-приложений мы вызываем
/// runApp(), передавая корневой виджет.
void main() {
  // Убеждаемся, что Flutter-движок полностью инициализирован.
  // Это нужно, если мы используем платформенные API до runApp().
  WidgetsFlutterBinding.ensureInitialized();

  // Настраиваем стиль системного UI (статус-бар, навигация).
  // Делаем статус-бар прозрачным для тёмной темы.
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: AppTheme.background,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Запускаем приложение!
  // runApp() принимает Widget и делает его корнем дерева виджетов.
  runApp(const CryptoLiveApp());
}

/// Корневой виджет приложения.
///
/// MaterialApp — это "обёртка", которая предоставляет:
/// - Навигацию (Navigator)
/// - Тему (Theme)
/// - Локализацию
/// - Обработку жестов "назад" на Android
/// - И многое другое
class CryptoLiveApp extends StatelessWidget {
  const CryptoLiveApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      // Название приложения (видно в переключателе задач)
      title: 'CryptoLive',

      // Убираем баннер "DEBUG" в правом верхнем углу
      debugShowCheckedModeBanner: false,

      // Применяем нашу тёмную тему
      theme: AppTheme.darkTheme,

      // Главный экран приложения
      home: const HomeScreen(),
    );
  }
}
