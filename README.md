# CryptoLive — Учебное приложение по WebSocket на Flutter

## Содержание лекции

1. [Что такое WebSocket?](#1-что-такое-websocket)
2. [Зачем нужен WebSocket, если есть HTTP?](#2-зачем-нужен-websocket-если-есть-http)
3. [Как работает WebSocket-соединение](#3-как-работает-websocket-соединение)
4. [Формат WebSocket-фрейма](#4-формат-websocket-фрейма)
5. [WebSocket vs другие технологии реального времени](#5-websocket-vs-другие-технологии-реального-времени)
6. [Библиотеки для работы с WebSocket во Flutter/Dart](#6-библиотеки-для-работы-с-websocket-во-flutterdart)
7. [Binance WebSocket API](#7-binance-websocket-api)
8. [Архитектура приложения CryptoLive](#8-архитектура-приложения-cryptolive)
9. [Частые ошибки и подводные камни](#9-частые-ошибки-и-подводные-камни)
10. [Полезные ссылки](#10-полезные-ссылки)

---

## 1. Что такое WebSocket?

**WebSocket** — это протокол связи, который обеспечивает **полнодуплексный** (двусторонний) канал передачи данных через одно TCP-соединение.

### Простыми словами:

Представь, что HTTP — это как **отправка писем**: ты отправляешь письмо (запрос), ждёшь, получаешь ответ. Каждый раз — новое письмо, новый конверт.

WebSocket — это как **телефонный звонок**: вы один раз "подключаетесь" (набираете номер), и после этого обе стороны могут говорить в любой момент, без необходимости заново звонить.

### Ключевые характеристики:

| Характеристика | Описание |
|---|---|
| **Полнодуплексность** | Клиент и сервер могут отправлять сообщения одновременно |
| **Постоянное соединение** | Соединение устанавливается один раз и остаётся открытым |
| **Низкие накладные расходы** | После установки соединения — минимальные заголовки (2-14 байт) |
| **Реальное время** | Сервер может "пушить" данные клиенту мгновенно |
| **Протокол** | Работает поверх TCP, начинается с HTTP Upgrade |

### Где используется:

- Биржи и трейдинг — цены в реальном времени (как в нашем приложении!)
- Чаты и мессенджеры — мгновенная доставка сообщений
- Онлайн-игры — синхронизация состояния между игроками
- Дашборды — метрики и графики в реальном времени
- Уведомления — push-уведомления без задержки
- Геолокация — отслеживание в реальном времени

---

## 2. Зачем нужен WebSocket, если есть HTTP?

### Проблема HTTP

HTTP работает по модели **"запрос-ответ"**:

```
Клиент → Сервер: "Какая сейчас цена BTC?"
Сервер → Клиент: "43,250.10 USDT"
(соединение закрыто)

... через 1 секунду ...

Клиент → Сервер: "Какая сейчас цена BTC?"
Сервер → Клиент: "43,251.30 USDT"
(соединение закрыто)

... и так далее ...
```

Это называется **polling** (опрос) — клиент регулярно спрашивает сервер "что нового?".

**Проблемы polling:**
- Избыточный трафик (заголовки HTTP каждый раз — ~800 байт!)
- Задержка (данные не мгновенные — ты узнаёшь только когда спросишь)
- Расход батареи (постоянные запросы)
- Нагрузка на сервер (тысячи клиентов опрашивают каждую секунду)

### Решение: WebSocket

```
Клиент → Сервер: "Давай установим WebSocket-соединение"
Сервер → Клиент: "Ок, соединение открыто!"

Сервер → Клиент: "Цена: 43,250.10" (мгновенно!)
Сервер → Клиент: "Цена: 43,251.30" (мгновенно!)
Сервер → Клиент: "Цена: 43,249.80" (мгновенно!)
... соединение остаётся открытым ...
```

### Сравнение:

| | HTTP Polling | WebSocket |
|---|---|---|
| Соединение | Новое для каждого запроса | Одно постоянное |
| Направление | Только клиент → сервер | Обе стороны |
| Заголовки | ~800 байт каждый раз | 2-14 байт на сообщение |
| Задержка | Зависит от интервала polling | Мгновенно |
| Нагрузка | Высокая | Низкая |

---

## 3. Как работает WebSocket-соединение

### Шаг 1: Handshake (рукопожатие)

WebSocket начинается как обычный HTTP-запрос. Клиент отправляет GET-запрос с специальными заголовками:

```http
GET /ws/btcusdt@trade HTTP/1.1
Host: stream.binance.com:9443
Upgrade: websocket              ← "Хочу переключиться на WebSocket"
Connection: Upgrade             ← "Прошу обновить протокол"
Sec-WebSocket-Key: dGhlIHNhbX...← Случайный ключ для безопасности
Sec-WebSocket-Version: 13       ← Версия протокола WebSocket
```

### Шаг 2: Сервер подтверждает

Если сервер поддерживает WebSocket, он отвечает:

```http
HTTP/1.1 101 Switching Protocols  ← Код 101 = "Переключаю протокол"
Upgrade: websocket
Connection: Upgrade
Sec-WebSocket-Accept: s3pPLMBi...← Подтверждение ключа
```

### Шаг 3: Соединение установлено!

После handshake протокол переключается с HTTP на WebSocket. TCP-соединение остаётся тем же самым, но теперь по нему передаются **WebSocket-фреймы** вместо HTTP-запросов.

```
┌──────────────────────────────────────────────────┐
│                    Handshake                      │
│                                                  │
│  Клиент ───── HTTP GET + Upgrade ──────► Сервер  │
│  Клиент ◄──── 101 Switching Protocols ── Сервер  │
│                                                  │
├──────────────────────────────────────────────────┤
│              WebSocket-соединение                 │
│                                                  │
│  Клиент ◄──── Фрейм (данные) ──────────  Сервер │
│  Клиент ◄──── Фрейм (данные) ──────────  Сервер │
│  Клиент ───── Фрейм (данные) ──────────► Сервер │
│  Клиент ◄──── Фрейм (данные) ──────────  Сервер │
│                      ...                         │
│                                                  │
├──────────────────────────────────────────────────┤
│                   Закрытие                        │
│                                                  │
│  Клиент ───── Close Frame ─────────────► Сервер  │
│  Клиент ◄──── Close Frame ──────────────  Сервер │
│                                                  │
└──────────────────────────────────────────────────┘
```

---

## 4. Формат WebSocket-фрейма

Каждое сообщение WebSocket упаковано в **фрейм** — компактную структуру данных:

```
 0                   1                   2                   3
 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1
+-+-+-+-+-------+-+-------------+-------------------------------+
|F|R|R|R| opcode|M| Payload len |    Extended payload length    |
|I|S|S|S|  (4)  |A|     (7)     |           (16/64)             |
|N|V|V|V|       |S|             |   (if payload len==126/127)   |
| |1|2|3|       |K|             |                               |
+-+-+-+-+-------+-+-------------+-------------------------------+
|     Masking-key (if MASK=1)   |          Payload Data         |
+-------------------------------+-------------------------------+
```

### Ключевые поля:

- **FIN** (1 бит) — это последний фрагмент сообщения? (обычно = 1)
- **Opcode** (4 бита) — тип фрейма:
  - `0x1` = текстовый (UTF-8)
  - `0x2` = бинарный
  - `0x8` = Close (закрытие)
  - `0x9` = Ping
  - `0xA` = Pong
- **MASK** (1 бит) — замаскированы ли данные (клиент → сервер = всегда да)
- **Payload length** — длина данных

### Почему это эффективно?

Заголовок фрейма = всего **2-14 байт** (против ~800 байт у HTTP-заголовков). При тысячах сообщений в секунду (как на бирже) — это огромная экономия трафика!

---

## 5. WebSocket vs другие технологии реального времени

### Server-Sent Events (SSE)

```
Клиент ────► HTTP GET ────► Сервер
Клиент ◄──── event: data ── Сервер  (только в одну сторону!)
Клиент ◄──── event: data ── Сервер
```

- Однонаправленный (сервер → клиент)
- Работает поверх HTTP
- Автоматическое переподключение
- Подходит для: ленты новостей, уведомления

### Long Polling

```
Клиент ────► HTTP GET ────► Сервер
              ... ждём ...
Клиент ◄──── ответ ──────── Сервер  (только когда есть данные)
Клиент ────► HTTP GET ────► Сервер  (сразу новый запрос)
              ... ждём ...
```

- Имитация реального времени через HTTP
- Каждый раз новый запрос
- Подходит для: простых чатов, когда WebSocket недоступен

### Сравнение:

| Критерий | WebSocket | SSE | Long Polling |
|---|---|---|---|
| Направление | Двустороннее | Только сервер→клиент | "Запрос-ответ" |
| Протокол | WebSocket (ws://) | HTTP | HTTP |
| Эффективность | Высокая | Средняя | Низкая |
| Поддержка | Везде | Нет IE | Везде |
| Сложность | Средняя | Низкая | Низкая |
| Использование | Чаты, игры, трейдинг | Уведомления | Простые обновления |

---

## 6. Библиотеки для работы с WebSocket во Flutter/Dart

### 1. `web_socket_channel` (используем в проекте)

**Официальная библиотека от команды Dart.** Кроссплатформенная абстракция над WebSocket.

```dart
import 'package:web_socket_channel/web_socket_channel.dart';

// Подключение
final channel = WebSocketChannel.connect(
  Uri.parse('wss://stream.binance.com:9443/ws/btcusdt@trade'),
);

// Чтение (Stream)
channel.stream.listen((message) {
  print('Получено: $message');
});

// Отправка (Sink)
channel.sink.add('{"method": "SUBSCRIBE", "params": ["btcusdt@trade"]}');

// Закрытие
channel.sink.close();
```

**Плюсы:**
- Официальная, хорошо поддерживается
- Работает на всех платформах (iOS, Android, Web, Desktop)
- Простой API: Stream для чтения, Sink для записи

**Минусы:**
- Нет встроенного автоматического переподключения
- Нет встроенного Ping/Pong

### 2. `dart:io` — WebSocket (только мобильные/desktop)

```dart
import 'dart:io';

// Подключение
final ws = await WebSocket.connect(
  'wss://stream.binance.com:9443/ws/btcusdt@trade',
);

// Чтение
ws.listen((message) {
  print('Получено: $message');
});

// Отправка
ws.add('Hello');

// Закрытие
await ws.close();
```

**Плюсы:**
- Встроена в Dart SDK — не нужны дополнительные пакеты
- Низкоуровневый контроль (можно задать заголовки, сжатие)

**Минусы:**
- Не работает на Web-платформе!
- Менее удобный API

### 3. `socket_io_client` — для Socket.IO серверов

```dart
import 'package:socket_io_client/socket_io_client.dart' as IO;

final socket = IO.io('http://localhost:3000', <String, dynamic>{
  'transports': ['websocket'],
});

socket.on('connect', (_) => print('Подключено!'));
socket.on('message', (data) => print('Сообщение: $data'));
socket.emit('chat', {'text': 'Hello!'});
```

**Плюсы:**
- Автоматическое переподключение
- Комнаты, пространства имён
- Fallback на polling если WebSocket недоступен

**Минусы:**
- Работает ТОЛЬКО с Socket.IO сервером (не чистый WebSocket!)
- Больший размер пакетов (свой протокол поверх WebSocket)

### 4. `riverpod` + `web_socket_channel` — для production

В production-приложениях WebSocket обычно оборачивают в state management:

```dart
// С использованием Riverpod
final binanceProvider = StreamProvider<TradeModel>((ref) {
  final channel = WebSocketChannel.connect(
    Uri.parse('wss://stream.binance.com:9443/ws/btcusdt@trade'),
  );

  ref.onDispose(() => channel.sink.close());

  return channel.stream
    .map((msg) => jsonDecode(msg))
    .map((json) => TradeModel.fromJson(json));
});
```

### Какую библиотеку выбрать?

```
Нужен чистый WebSocket?
├── Да → web_socket_channel (наш выбор!)
└── Нет
    └── Сервер на Socket.IO?
        ├── Да → socket_io_client
        └── Нет → web_socket_channel
```

---

## 7. Binance WebSocket API

### Базовый URL

```
wss://stream.binance.com:9443/ws/<streamName>
```

### Доступные потоки (streams)

#### Trade Stream — отдельные сделки
```
wss://stream.binance.com:9443/ws/btcusdt@trade
```
```json
{
  "e": "trade",
  "E": 1672515782136,
  "s": "BTCUSDT",
  "t": 12345,
  "p": "43250.10",
  "q": "0.001",
  "T": 1672515782136,
  "m": true
}
```

#### Ticker Stream — статистика за 24ч
```
wss://stream.binance.com:9443/ws/btcusdt@ticker
```

#### Kline/Candlestick Stream — свечи
```
wss://stream.binance.com:9443/ws/btcusdt@kline_1m
```
Интервалы: `1m`, `3m`, `5m`, `15m`, `30m`, `1h`, `4h`, `1d`, `1w`, `1M`

#### Depth Stream — стакан ордеров
```
wss://stream.binance.com:9443/ws/btcusdt@depth20@100ms
```

### Комбинированные потоки

Можно получать несколько потоков через одно соединение:

```
wss://stream.binance.com:9443/stream?streams=btcusdt@trade/btcusdt@ticker
```

Формат ответа:
```json
{
  "stream": "btcusdt@trade",
  "data": { ... }
}
```

### Ограничения

- Максимум **5 сообщений в секунду** от клиента
- Максимум **1024 потоков** на одно соединение
- Соединение закрывается через **24 часа** (нужно переподключение)
- При отсутствии пинга — закрытие через **10 минут**

---

## 8. Архитектура приложения CryptoLive

```
┌──────────────────────────────────────────────────┐
│                    UI Layer                       │
│                                                   │
│  ┌──────────┐  ┌──────────┐  ┌──────────────┐    │
│  │  Price    │  │  Ticker  │  │  Trade List  │    │
│  │  Display  │  │  Card    │  │  (SliverList)│    │
│  └──────────┘  └──────────┘  └──────────────┘    │
│  ┌──────────┐  ┌──────────┐  ┌──────────────┐    │
│  │  Mini    │  │  Symbol  │  │  Connection  │    │
│  │  Chart   │  │  Selector│  │  Indicator   │    │
│  └──────────┘  └──────────┘  └──────────────┘    │
│                                                   │
├─────────────┬─────────────────────────────────────┤
│  HomeScreen │    StreamSubscription.listen()       │
│  (State)    │    → setState() → rebuild UI         │
├─────────────┴─────────────────────────────────────┤
│                 Service Layer                      │
│                                                   │
│  ┌─────────────────────────────────────────┐      │
│  │       BinanceWebSocketService           │      │
│  │                                         │      │
│  │  Stream<TradeModel> tradeStream         │      │
│  │  Stream<TickerModel> tickerStream       │      │
│  │  Stream<bool> connectionStatus          │      │
│  │  Stream<String> errorStream             │      │
│  │                                         │      │
│  │  connect() / disconnect() / dispose()   │      │
│  └──────────┬──────────────────────────────┘      │
│             │                                     │
├─────────────┼─────────────────────────────────────┤
│  Transport  │                                     │
│             │                                     │
│  ┌──────────▼──────────────────────────────┐      │
│  │       WebSocketChannel                  │      │
│  │  (web_socket_channel package)           │      │
│  │                                         │      │
│  │  .stream → чтение данных                │      │
│  │  .sink   → отправка данных              │      │
│  └──────────┬──────────────────────────────┘      │
│             │                                     │
├─────────────┼─────────────────────────────────────┤
│  Network    │                                     │
│             │                                     │
│  ┌──────────▼──────────────────────────────┐      │
│  │   wss://stream.binance.com:9443/...     │      │
│  │   (Binance WebSocket API)               │      │
│  └─────────────────────────────────────────┘      │
│                                                   │
└───────────────────────────────────────────────────┘
```

### Поток данных:

1. `BinanceWebSocketService.connect()` открывает WebSocket-соединение
2. Данные приходят в `WebSocketChannel.stream` как JSON-строки
3. Сервис парсит JSON в модели (`TradeModel`, `TickerModel`)
4. Модели отправляются в `StreamController`'ы
5. `HomeScreen` подписан на эти потоки через `StreamSubscription`
6. При получении новых данных вызывается `setState()`
7. Flutter перестраивает изменённые виджеты

---

## 9. Частые ошибки и подводные камни

### 1. Забыл отменить подписку (Memory Leak)

```dart
// ПЛОХО — утечка памяти!
@override
void initState() {
  super.initState();
  wsService.tradeStream.listen((trade) {
    setState(() { /* ... */ });
  });
}

// ХОРОШО — сохраняем и отменяем подписку
StreamSubscription? _sub;

@override
void initState() {
  super.initState();
  _sub = wsService.tradeStream.listen((trade) {
    setState(() { /* ... */ });
  });
}

@override
void dispose() {
  _sub?.cancel(); // Обязательно!
  super.dispose();
}
```

### 2. setState() после dispose()

```dart
// ПЛОХО — может вызвать ошибку!
wsService.tradeStream.listen((trade) {
  setState(() { /* ... */ }); // Widget может быть уже уничтожен!
});

// ХОРОШО — проверяем mounted
wsService.tradeStream.listen((trade) {
  if (mounted) {
    setState(() { /* ... */ });
  }
});
```

### 3. Нет обработки переподключения

```dart
// ПЛОХО — при обрыве связи приложение "замирает"
channel.stream.listen((msg) { /* ... */ });

// ХОРОШО — обрабатываем ошибки и переподключаемся
channel.stream.listen(
  (msg) { /* обработка */ },
  onError: (e) { reconnect(); },
  onDone: () { reconnect(); },
);
```

### 4. Не закрыл WebSocket при переходе на другой экран

```dart
// ПЛОХО — соединение остаётся открытым, тратит трафик
Navigator.push(context, ...);

// ХОРОШО — закрываем соединение
@override
void dispose() {
  wsService.disconnect();
  super.dispose();
}
```

### 5. Слишком много данных в UI

```dart
// ПЛОХО — список растёт бесконечно → тормоза
trades.add(newTrade);

// ХОРОШО — ограничиваем размер
trades.insert(0, newTrade);
if (trades.length > 50) {
  trades.removeRange(50, trades.length);
}
```

---

## 10. Полезные ссылки

### Спецификации и документация
- [RFC 6455 — WebSocket Protocol](https://tools.ietf.org/html/rfc6455) — официальная спецификация
- [MDN — WebSocket API](https://developer.mozilla.org/en-US/docs/Web/API/WebSocket) — документация Mozilla
- [Binance WebSocket API](https://binance-docs.github.io/apidocs/spot/en/#websocket-market-streams) — документация Binance

### Flutter-пакеты
- [web_socket_channel](https://pub.dev/packages/web_socket_channel) — основная библиотека
- [socket_io_client](https://pub.dev/packages/socket_io_client) — для Socket.IO серверов
- [fl_chart](https://pub.dev/packages/fl_chart) — графики

### Инструменты для тестирования
- [Postman](https://www.postman.com/) — поддерживает WebSocket
- [websocat](https://github.com/nickel-org/websocat) — CLI-клиент для WebSocket
- `wscat` — ещё один CLI-клиент (`npm install -g wscat`)

```bash
# Пример использования wscat для тестирования:
wscat -c wss://stream.binance.com:9443/ws/btcusdt@trade
```

---

## Запуск приложения

```bash
# Установка зависимостей
flutter pub get

# Запуск на устройстве
flutter run

# Запуск на конкретной платформе
flutter run -d ios
flutter run -d android
```

## Структура проекта

```
lib/
├── main.dart                          — Точка входа
├── models/
│   ├── trade_model.dart               — Модель сделки (trade)
│   └── ticker_model.dart              — Модель тикера (24ч статистика)
├── services/
│   └── binance_websocket_service.dart — WebSocket-сервис (подключение, парсинг)
├── screens/
│   └── home_screen.dart               — Главный экран (управление состоянием)
├── widgets/
│   ├── price_display.dart             — Анимированное отображение цены
│   ├── ticker_card.dart               — Карточка со статистикой 24ч
│   ├── trade_list_item.dart           — Элемент списка сделок
│   ├── connection_indicator.dart      — Индикатор WebSocket-подключения
│   ├── symbol_selector.dart           — Выбор торговой пары
│   └── mini_chart.dart                — Мини-график цены в реальном времени
└── theme/
    └── app_theme.dart                 — Тема и стили приложения
```
