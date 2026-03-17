/// Модель данных для сделки (trade) с Binance WebSocket API.
///
/// Binance отправляет данные о каждой совершённой сделке в реальном времени.
/// Эта модель парсит JSON-ответ и хранит нужные нам поля.
///
/// Пример JSON от Binance (stream: <symbol>@trade):
/// ```json
/// {
///   "e": "trade",        // Тип события
///   "E": 1672515782136,  // Время события (timestamp в миллисекундах)
///   "s": "BTCUSDT",      // Символ торговой пары
///   "t": 12345,          // ID сделки
///   "p": "43250.10",     // Цена сделки (строка!)
///   "q": "0.001",        // Количество (строка!)
///   "T": 1672515782136,  // Время сделки
///   "m": true,           // Является ли покупатель маркет-мейкером
///   "M": true            // Игнорируем
/// }
/// ```
class TradeModel {
  /// Символ торговой пары, например "BTCUSDT"
  final String symbol;

  /// Цена, по которой была совершена сделка
  final double price;

  /// Объём (количество) в сделке
  final double quantity;

  /// Время совершения сделки (Unix timestamp в миллисекундах)
  final DateTime time;

  /// true = продажа (sell), false = покупка (buy)
  /// Поле "m" в API Binance означает:
  /// true — покупатель является маркет-мейкером, значит это SELL
  /// false — продавец является маркет-мейкером, значит это BUY
  final bool isSell;

  /// ID сделки на бирже
  final int tradeId;

  TradeModel({
    required this.symbol,
    required this.price,
    required this.quantity,
    required this.time,
    required this.isSell,
    required this.tradeId,
  });

  /// Фабричный конструктор для создания модели из JSON (Map).
  ///
  /// [json] — декодированный JSON-объект, полученный из WebSocket.
  /// Обрати внимание: цена и количество приходят как строки ("p", "q"),
  /// поэтому мы парсим их через double.parse().
  factory TradeModel.fromJson(Map<String, dynamic> json) {
    return TradeModel(
      symbol: json['s'] as String,
      price: double.parse(json['p'] as String),
      quantity: double.parse(json['q'] as String),
      // Конвертируем Unix timestamp (миллисекунды) в DateTime
      time: DateTime.fromMillisecondsSinceEpoch(json['T'] as int),
      // m = true означает, что покупатель — маркет-мейкер (т.е. это продажа)
      isSell: json['m'] as bool,
      tradeId: json['t'] as int,
    );
  }

  /// Общая стоимость сделки в USDT (цена × количество)
  double get total => price * quantity;
}
