/// Модель данных для тикера (ticker) с Binance WebSocket API.
///
/// Тикер — это сводная информация по торговой паре за последние 24 часа.
/// Содержит текущую цену, изменение за 24ч, объём торгов и т.д.
///
/// Пример JSON от Binance (stream: <symbol>@ticker):
/// ```json
/// {
///   "e": "24hrTicker",   // Тип события
///   "s": "BTCUSDT",      // Символ
///   "p": "150.00",       // Изменение цены за 24ч
///   "P": "0.35",         // Изменение цены в процентах за 24ч
///   "c": "43250.10",     // Текущая (последняя) цена
///   "h": "43500.00",     // Максимальная цена за 24ч
///   "l": "42800.00",     // Минимальная цена за 24ч
///   "v": "12345.678",    // Объём в базовой валюте за 24ч
///   "q": "534000000.00", // Объём в котировочной валюте за 24ч
///   "O": 1672429382136,  // Время открытия статистики
///   "C": 1672515782136,  // Время закрытия статистики
///   ...
/// }
/// ```
class TickerModel {
  /// Символ торговой пары
  final String symbol;

  /// Последняя (текущая) цена
  final double lastPrice;

  /// Изменение цены за 24 часа (абсолютное значение)
  final double priceChange;

  /// Изменение цены за 24 часа в процентах
  final double priceChangePercent;

  /// Максимальная цена за 24 часа
  final double highPrice;

  /// Минимальная цена за 24 часа
  final double lowPrice;

  /// Объём торгов за 24 часа (в базовой валюте, например BTC)
  final double volume;

  /// Объём торгов за 24 часа (в котировочной валюте, например USDT)
  final double quoteVolume;

  TickerModel({
    required this.symbol,
    required this.lastPrice,
    required this.priceChange,
    required this.priceChangePercent,
    required this.highPrice,
    required this.lowPrice,
    required this.volume,
    required this.quoteVolume,
  });

  /// Фабричный конструктор для парсинга JSON от Binance.
  ///
  /// Все числовые значения приходят как строки — это особенность API Binance,
  /// чтобы избежать потери точности при передаче чисел с плавающей запятой.
  factory TickerModel.fromJson(Map<String, dynamic> json) {
    return TickerModel(
      symbol: json['s'] as String,
      lastPrice: double.parse(json['c'] as String),
      priceChange: double.parse(json['p'] as String),
      priceChangePercent: double.parse(json['P'] as String),
      highPrice: double.parse(json['h'] as String),
      lowPrice: double.parse(json['l'] as String),
      volume: double.parse(json['v'] as String),
      quoteVolume: double.parse(json['q'] as String),
    );
  }

  /// Растёт ли цена (положительное изменение за 24ч)
  bool get isPositive => priceChangePercent >= 0;

  /// Красивое отображение символа без "USDT" на конце
  /// Например: "BTCUSDT" → "BTC"
  String get baseAsset => symbol.replaceAll('USDT', '');
}
