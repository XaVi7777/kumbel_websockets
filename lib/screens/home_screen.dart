import 'dart:async';

import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

import '../models/trade_model.dart';
import '../models/ticker_model.dart';
import '../services/binance_websocket_service.dart';
import '../theme/app_theme.dart';
import '../widgets/connection_indicator.dart';
import '../widgets/mini_chart.dart';
import '../widgets/price_display.dart';
import '../widgets/symbol_selector.dart';
import '../widgets/ticker_card.dart';
import '../widgets/trade_list_item.dart';

/// Главный экран приложения — центр управления всеми WebSocket-данными.
///
/// Этот экран:
/// 1. Создаёт и управляет BinanceWebSocketService
/// 2. Подписывается на потоки данных (trades, ticker)
/// 3. Обновляет UI при получении новых данных
/// 4. Управляет списком последних сделок и точек графика
///
/// ## Архитектура:
///
/// В реальном приложении стоит использовать state management
/// (BLoC, Provider, Riverpod и т.д.), но для учебного примера
/// мы используем StatefulWidget + StreamSubscription, чтобы
/// показать работу с потоками данных напрямую.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  /// Сервис для работы с Binance WebSocket
  late BinanceWebSocketService _wsService;

  /// Подписки на потоки данных.
  /// Мы сохраняем ссылки, чтобы отменить подписки при dispose()
  StreamSubscription<TradeModel>? _tradeSub;
  StreamSubscription<TickerModel>? _tickerSub;
  StreamSubscription<bool>? _connectionSub;
  StreamSubscription<String>? _errorSub;

  /// Текущий выбранный символ
  String _selectedSymbol = 'btcusdt';

  /// Последние данные тикера (может быть null до первого обновления)
  TickerModel? _ticker;

  /// Список последних сделок (максимум 50)
  final List<TradeModel> _trades = [];

  /// Точки цены для графика (максимум 100)
  final List<double> _chartPrices = [];

  /// Статус подключения
  bool _isConnected = false;

  /// Контроллер анимации для заголовка
  late AnimationController _headerAnimController;
  late Animation<double> _headerFadeAnimation;

  // === БАТЧИНГ ОБНОВЛЕНИЙ UI ===
  //
  // Binance шлёт десятки сообщений в секунду.
  // Если вызывать setState() на каждое — UI будет "мигать",
  // потому что Flutter перестраивает виджеты быстрее, чем
  // человеческий глаз может воспринять изменения.
  //
  // Решение: накапливаем данные в буферах и применяем
  // их к UI с фиксированной частотой (5 раз в секунду = 200мс).
  // Это даёт плавные обновления без мерцания.

  /// Буфер для новых сделок, ожидающих отображения
  final List<TradeModel> _pendingTrades = [];

  /// Буфер для последнего тикера (нам нужен только самый свежий)
  TickerModel? _pendingTicker;

  /// Флаг: есть ли данные для обновления UI
  bool _hasPendingUpdates = false;

  /// Таймер, который "сливает" буфер в UI каждые 200мс.
  /// 200мс = 5 обновлений в секунду — достаточно плавно для глаза,
  /// но не вызывает мерцания.
  Timer? _uiUpdateTimer;

  @override
  void initState() {
    super.initState();

    // Инициализация анимации заголовка
    _headerAnimController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _headerFadeAnimation = CurvedAnimation(
      parent: _headerAnimController,
      curve: Curves.easeOut,
    );
    _headerAnimController.forward();

    // Создаём WebSocket-сервис
    _wsService = BinanceWebSocketService();

    // Запускаем периодический таймер для обновления UI.
    // Каждые 200мс проверяем, есть ли новые данные, и если да — обновляем UI.
    _uiUpdateTimer = Timer.periodic(const Duration(milliseconds: 200), (_) {
      _flushPendingUpdates();
    });

    // Подписываемся на все потоки данных
    _setupSubscriptions();

    // Подключаемся к выбранной торговой паре
    _wsService.connect(_selectedSymbol);
  }

  /// "Сливает" накопленные данные из буферов в UI одним вызовом setState().
  ///
  /// Вместо 20-30 вызовов setState() в секунду — только 5.
  /// Каждый вызов применяет ВСЕ накопленные изменения разом.
  void _flushPendingUpdates() {
    if (!_hasPendingUpdates || !mounted) return;

    setState(() {
      // Применяем все накопленные сделки разом
      if (_pendingTrades.isNotEmpty) {
        _trades.insertAll(0, _pendingTrades);

        // Добавляем цены в массив для графика
        for (final trade in _pendingTrades) {
          _chartPrices.add(trade.price);
        }

        _pendingTrades.clear();

        // Ограничиваем размеры списков
        if (_trades.length > 50) {
          _trades.removeRange(50, _trades.length);
        }
        if (_chartPrices.length > 100) {
          _chartPrices.removeRange(0, _chartPrices.length - 100);
        }
      }

      // Применяем последний тикер
      if (_pendingTicker != null) {
        _ticker = _pendingTicker;
        _pendingTicker = null;
      }
    });

    _hasPendingUpdates = false;
  }

  /// Настройка подписок на потоки данных из WebSocket-сервиса.
  ///
  /// ВАЖНО: подписки НЕ вызывают setState() напрямую!
  /// Вместо этого данные складываются в буферы (_pendingTrades,
  /// _pendingTicker), а таймер _uiUpdateTimer сливает их
  /// в UI каждые 200мс одним вызовом setState().
  void _setupSubscriptions() {
    // Подписка на сделки — складываем в буфер
    _tradeSub = _wsService.tradeStream.listen((trade) {
      _pendingTrades.insert(0, trade);
      _hasPendingUpdates = true;
    });

    // Подписка на тикер — сохраняем только последний
    _tickerSub = _wsService.tickerStream.listen((ticker) {
      _pendingTicker = ticker;
      _hasPendingUpdates = true;
    });

    // Подписка на статус подключения — это редкое событие,
    // можно обновлять сразу
    _connectionSub = _wsService.connectionStatus.listen((status) {
      setState(() {
        _isConnected = status;
      });
    });

    // Подписка на ошибки — показываем SnackBar
    _errorSub = _wsService.errorStream.listen((error) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(error),
            backgroundColor: AppTheme.bearish,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
        );
      }
    });
  }

  /// Переключение на другую торговую пару.
  ///
  /// При смене пары нужно:
  /// 1. Очистить старые данные
  /// 2. Подключиться к новому потоку WebSocket
  void _onSymbolChanged(String symbol) {
    if (symbol == _selectedSymbol) return;

    setState(() {
      _selectedSymbol = symbol;
      _ticker = null;
      _trades.clear();
      _chartPrices.clear();
      _pendingTrades.clear();
      _pendingTicker = null;
      _hasPendingUpdates = false;
    });

    // Переподключаемся к новому символу
    _wsService.connect(symbol);
  }

  @override
  void dispose() {
    // КРИТИЧЕСКИ ВАЖНО: отменяем все подписки и освобождаем ресурсы!
    //
    // Если забыть отменить подписки:
    // - Будут утечки памяти
    // - setState() может вызываться на unmounted widget
    // - Ошибка: "setState() called after dispose()"
    _uiUpdateTimer?.cancel();
    _tradeSub?.cancel();
    _tickerSub?.cancel();
    _connectionSub?.cancel();
    _errorSub?.cancel();
    _wsService.dispose();
    _headerAnimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppTheme.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _headerFadeAnimation,
          child: CustomScrollView(
            // CustomScrollView позволяет комбинировать разные
            // типы прокручиваемого контента (Slivers)
            slivers: [
              // === ЗАГОЛОВОК (AppBar) ===
              _buildAppBar(),

              // === ВЫБОР ТОРГОВОЙ ПАРЫ ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 8, bottom: 16),
                  child: SymbolSelector(
                    selectedSymbol: _selectedSymbol,
                    onSymbolSelected: _onSymbolChanged,
                  ),
                ),
              ),

              // === ЦЕНА ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: _buildPriceSection(),
                ),
              ),

              // === ТИКЕР (24ч статистика) ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: _buildTickerSection(),
                ),
              ),

              // === ГРАФИК ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: MiniChart(
                    prices: _chartPrices,
                    isPositive: _ticker?.isPositive ?? true,
                  ),
                ),
              ),

              // === ЗАГОЛОВОК СПИСКА СДЕЛОК ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: AppTheme.accent.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: const Icon(
                          Icons.swap_vert_rounded,
                          color: AppTheme.accent,
                          size: 18,
                        ),
                      ),
                      const SizedBox(width: 10),
                      const Text(
                        'Последние сделки',
                        style: TextStyle(
                          color: AppTheme.textPrimary,
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const Spacer(),
                      // Счётчик сделок
                      AnimatedSwitcher(
                        duration: const Duration(milliseconds: 300),
                        child: Text(
                          '${_trades.length}',
                          key: ValueKey(_trades.length),
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              // === ЗАГОЛОВКИ СТОЛБЦОВ ===
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Row(
                    children: [
                      const SizedBox(width: 44),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Тип / Время',
                          style: TextStyle(
                            color: AppTheme.textSecondary.withValues(alpha: 0.6),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                      Expanded(
                        flex: 3,
                        child: Text(
                          'Цена',
                          style: TextStyle(
                            color: AppTheme.textSecondary.withValues(alpha: 0.6),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        flex: 2,
                        child: Text(
                          'Объём',
                          style: TextStyle(
                            color: AppTheme.textSecondary.withValues(alpha: 0.6),
                            fontSize: 10,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.right,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SliverToBoxAdapter(child: SizedBox(height: 8)),

              // === СПИСОК СДЕЛОК ===
              _buildTradeList(),

              // Отступ внизу
              const SliverToBoxAdapter(child: SizedBox(height: 32)),
            ],
          ),
        ),
      ),
    );
  }

  /// AppBar с названием и индикатором соединения
  Widget _buildAppBar() {
    return SliverAppBar(
      floating: true,
      backgroundColor: AppTheme.background,
      elevation: 0,
      title: Row(
        children: [
          // Логотип-иконка
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              gradient: AppTheme.bullishGradient,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Icon(
              Icons.show_chart_rounded,
              color: Colors.white,
              size: 20,
            ),
          ),
          const SizedBox(width: 10),
          const Text(
            'CryptoLive',
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: 20,
            ),
          ),
        ],
      ),
      actions: [
        // Индикатор подключения WebSocket
        Padding(
          padding: const EdgeInsets.only(right: 16),
          child: ConnectionIndicator(isConnected: _isConnected),
        ),
      ],
    );
  }

  /// Секция с текущей ценой.
  ///
  /// Если данных ещё нет — показываем shimmer-скелетон.
  /// Shimmer — это анимация "мерцания", которая показывает пользователю,
  /// что данные загружаются (вместо скучного спиннера).
  Widget _buildPriceSection() {
    if (_ticker == null) {
      // Shimmer-заглушка пока данные не загрузились
      return Shimmer.fromColors(
        baseColor: AppTheme.surface,
        highlightColor: AppTheme.border,
        child: Container(
          height: 60,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(12),
          ),
        ),
      );
    }

    return Column(
      children: [
        // Название пары
        Text(
          '${_ticker!.baseAsset} / USDT',
          style: const TextStyle(
            color: AppTheme.textSecondary,
            fontSize: 14,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 4),
        // Анимированная цена
        PriceDisplay(
          price: _ticker!.lastPrice,
          fontSize: 36,
        ),
      ],
    );
  }

  /// Секция с тикером (24ч статистика).
  Widget _buildTickerSection() {
    if (_ticker == null) {
      // Shimmer-заглушка
      return Shimmer.fromColors(
        baseColor: AppTheme.surface,
        highlightColor: AppTheme.border,
        child: Container(
          height: 120,
          decoration: BoxDecoration(
            color: AppTheme.surface,
            borderRadius: BorderRadius.circular(20),
          ),
        ),
      );
    }

    return TickerCard(ticker: _ticker!);
  }

  /// Список сделок.
  ///
  /// SliverList — это оптимизированный список для CustomScrollView.
  /// Он создаёт элементы только для видимых на экране сделок
  /// (ленивая загрузка / lazy loading), что важно для производительности.
  Widget _buildTradeList() {
    if (_trades.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            children: [
              // Анимированная иконка загрузки
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0.0, end: 1.0),
                duration: const Duration(seconds: 1),
                builder: (context, value, child) {
                  return Opacity(
                    opacity: value,
                    child: Transform.translate(
                      offset: Offset(0, 20 * (1 - value)),
                      child: child,
                    ),
                  );
                },
                child: Column(
                  children: [
                    SizedBox(
                      width: 32,
                      height: 32,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: AppTheme.accent.withValues(alpha: 0.5),
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Ожидание сделок...',
                      style: TextStyle(
                        color: AppTheme.textSecondary,
                        fontSize: 14,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, index) {
            return TradeListItem(
              // Используем tradeId как ключ, чтобы Flutter мог
              // эффективно определять какие элементы изменились
              key: ValueKey(_trades[index].tradeId),
              trade: _trades[index],
            );
          },
          childCount: _trades.length,
        ),
      ),
    );
  }
}
