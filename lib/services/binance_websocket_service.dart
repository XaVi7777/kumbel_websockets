import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

import '../models/trade_model.dart';
import '../models/ticker_model.dart';

/// Сервис для работы с Binance WebSocket API.
///
/// ## Что такое WebSocket?
///
/// WebSocket — это протокол полнодуплексной связи поверх TCP-соединения.
/// В отличие от HTTP (запрос → ответ), WebSocket позволяет серверу
/// отправлять данные клиенту в любой момент без запроса.
///
/// ## Как работает подключение:
///
/// 1. Клиент отправляет HTTP-запрос с заголовком "Upgrade: websocket"
/// 2. Сервер отвечает "101 Switching Protocols"
/// 3. TCP-соединение остаётся открытым
/// 4. Обе стороны могут отправлять сообщения в любой момент
///
/// ## Binance WebSocket API:
///
/// Базовый URL: wss://stream.binance.com:9443/ws/
/// Доступные потоки (streams):
/// - <symbol>@trade — сделки в реальном времени
/// - <symbol>@ticker — тикер (сводка за 24ч)
/// - <symbol>@kline_<interval> — свечи (например, kline_1m)
/// - <symbol>@depth — стакан ордеров
///
/// Можно комбинировать несколько потоков:
/// wss://stream.binance.com:9443/stream?streams=btcusdt@trade/ethusdt@trade
///
class BinanceWebSocketService {
  /// WebSocket-канал из пакета web_socket_channel.
  ///
  /// Пакет web_socket_channel — это абстракция над WebSocket,
  /// которая работает одинаково на всех платформах (iOS, Android, Web).
  /// Он предоставляет Stream для чтения и Sink для записи.
  WebSocketChannel? _channel;

  /// Контроллер потока для сделок (trades).
  ///
  /// StreamController — это "мост" между WebSocket и нашим UI.
  /// Он принимает данные из WebSocket и раздаёт их всем подписчикам.
  /// broadcast() позволяет иметь несколько подписчиков одновременно.
  final _tradeController = StreamController<TradeModel>.broadcast();

  /// Контроллер потока для тикера.
  final _tickerController = StreamController<TickerModel>.broadcast();

  /// Контроллер для статуса соединения.
  /// true = подключены, false = отключены
  final _connectionStatusController = StreamController<bool>.broadcast();

  /// Контроллер для ошибок — чтобы UI мог показывать ошибки пользователю.
  final _errorController = StreamController<String>.broadcast();

  /// Публичные потоки (Streams), на которые подписывается UI.
  ///
  /// Stream — это последовательность асинхронных событий.
  /// UI подписывается на них через StreamBuilder или listen().
  Stream<TradeModel> get tradeStream => _tradeController.stream;
  Stream<TickerModel> get tickerStream => _tickerController.stream;
  Stream<bool> get connectionStatus => _connectionStatusController.stream;
  Stream<String> get errorStream => _errorController.stream;

  /// Текущий статус подключения
  bool _isConnected = false;
  bool get isConnected => _isConnected;

  /// Текущий символ (торговая пара), к которому мы подключены
  String _currentSymbol = '';
  String get currentSymbol => _currentSymbol;

  /// Таймер для автоматического переподключения (reconnect).
  ///
  /// Если соединение обрывается (интернет пропал, сервер закрыл),
  /// мы автоматически пытаемся переподключиться через 3 секунды.
  Timer? _reconnectTimer;

  /// Подписка на поток данных из WebSocket
  StreamSubscription? _subscription;

  /// Подключение к Binance WebSocket API.
  ///
  /// [symbol] — торговая пара в нижнем регистре, например "btcusdt".
  ///
  /// Мы подключаемся к комбинированному потоку (combined stream),
  /// который позволяет получать и сделки, и тикер одновременно
  /// через один WebSocket-канал.
  void connect(String symbol) {
    // Приводим символ к нижнему регистру (требование API Binance)
    _currentSymbol = symbol.toLowerCase();

    // Отключаемся от предыдущего соединения, если оно было
    disconnect();

    // Формируем URL для комбинированного потока.
    // Формат: /stream?streams=поток1/поток2/поток3
    final url =
        'wss://stream.binance.com:9443/stream?streams='
        '$_currentSymbol@trade/$_currentSymbol@ticker';

    try {
      // Создаём WebSocket-канал.
      // WebSocketChannel.connect() выполняет "рукопожатие" (handshake):
      // 1. Отправляет HTTP GET с заголовком "Upgrade: websocket"
      // 2. Получает ответ "101 Switching Protocols"
      // 3. Соединение установлено!
      _channel = WebSocketChannel.connect(Uri.parse(url));

      // Обновляем статус подключения
      _isConnected = true;
      _connectionStatusController.add(true);

      // Подписываемся на поток данных из WebSocket.
      //
      // _channel!.stream — это Stream, который выдаёт каждое
      // сообщение, полученное от сервера.
      // Сообщения приходят как строки в формате JSON.
      _subscription = _channel!.stream.listen(
        // onData — вызывается при получении каждого сообщения
        _onMessage,

        // onError — вызывается при ошибке соединения
        onError: (error) {
          _errorController.add('Ошибка WebSocket: $error');
          _handleDisconnect();
        },

        // onDone — вызывается когда соединение закрыто
        // (сервером или из-за обрыва сети)
        onDone: () {
          _handleDisconnect();
        },

        // cancelOnError: false — не отменяем подписку при ошибке,
        // даём возможность переподключиться
        cancelOnError: false,
      );
    } catch (e) {
      _errorController.add('Не удалось подключиться: $e');
      _handleDisconnect();
    }
  }

  /// Обработка входящего сообщения из WebSocket.
  ///
  /// Каждое сообщение — это JSON-строка. Для комбинированного потока
  /// формат такой:
  /// ```json
  /// {
  ///   "stream": "btcusdt@trade",   // имя потока
  ///   "data": { ... }              // данные события
  /// }
  /// ```
  void _onMessage(dynamic message) {
    try {
      // Декодируем JSON-строку в Map
      final decoded = jsonDecode(message as String) as Map<String, dynamic>;

      // Определяем тип потока по полю "stream"
      final stream = decoded['stream'] as String;
      final data = decoded['data'] as Map<String, dynamic>;

      if (stream.endsWith('@trade')) {
        // Это сделка — парсим и отправляем в tradeStream
        final trade = TradeModel.fromJson(data);
        _tradeController.add(trade);
      } else if (stream.endsWith('@ticker')) {
        // Это тикер — парсим и отправляем в tickerStream
        final ticker = TickerModel.fromJson(data);
        _tickerController.add(ticker);
      }
    } catch (e) {
      // Если JSON невалидный или парсинг не удался — логируем ошибку.
      // В production-приложении здесь стоит использовать логгер.
      _errorController.add('Ошибка парсинга: $e');
    }
  }

  /// Обработка отключения — запускает автоматическое переподключение.
  ///
  /// Автоматическое переподключение (reconnect) — важная часть
  /// работы с WebSocket. Соединение может оборваться по многим причинам:
  /// - Пропал интернет
  /// - Сервер перезагрузился
  /// - Таймаут неактивности
  /// - Сетевые проблемы
  void _handleDisconnect() {
    _isConnected = false;
    _connectionStatusController.add(false);

    // Отменяем предыдущий таймер переподключения, если он был
    _reconnectTimer?.cancel();

    // Пытаемся переподключиться через 3 секунды
    if (_currentSymbol.isNotEmpty) {
      _reconnectTimer = Timer(const Duration(seconds: 3), () {
        connect(_currentSymbol);
      });
    }
  }

  /// Отключение от WebSocket.
  ///
  /// Важно корректно закрывать соединение:
  /// 1. Отменяем таймер переподключения
  /// 2. Отменяем подписку на поток
  /// 3. Закрываем WebSocket-канал (отправляет Close frame)
  void disconnect() {
    _reconnectTimer?.cancel();
    _subscription?.cancel();

    // sink.close() отправляет Close frame серверу.
    // Close frame — это специальное сообщение WebSocket-протокола,
    // которое говорит: "я хочу закрыть соединение".
    // Сервер отвечает своим Close frame, и соединение завершается.
    _channel?.sink.close();
    _channel = null;

    _isConnected = false;
  }

  /// Полное освобождение ресурсов.
  ///
  /// Вызывается когда сервис больше не нужен (например, при закрытии приложения).
  /// Закрываем все StreamController'ы, чтобы избежать утечек памяти.
  void dispose() {
    disconnect();
    _tradeController.close();
    _tickerController.close();
    _connectionStatusController.close();
    _errorController.close();
  }
}
