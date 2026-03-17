import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/trade_model.dart';
import '../theme/app_theme.dart';

/// Элемент списка сделок.
///
/// ПОЧЕМУ НЕТ АНИМАЦИЙ НА КАЖДОМ ЭЛЕМЕНТЕ:
///
/// Binance отправляет десятки сделок в секунду. Если каждый элемент
/// будет запускать SlideTransition + FadeTransition при создании,
/// это вызывает мерцание (flickering) — каждый новый элемент
/// "мигает" при появлении, а их приходят десятки.
///
/// Правильный подход для high-frequency data:
/// - Элементы списка — статичные (без entry-анимаций)
/// - Цвет фона уже визуально отделяет BUY/SELL
/// - Новые элементы появляются сверху списка — это само по себе
///   создаёт эффект "живого потока"
///
/// Анимации уместны там, где обновления редкие (1-2 раза в секунду),
/// например: чат, лента уведомлений. Для биржевого потока — нет.
class TradeListItem extends StatelessWidget {
  /// Данные сделки
  final TradeModel trade;

  const TradeListItem({
    super.key,
    required this.trade,
  });

  @override
  Widget build(BuildContext context) {
    // Определяем цвет в зависимости от типа сделки (buy/sell)
    final color = trade.isSell ? AppTheme.bearish : AppTheme.bullish;
    final icon = trade.isSell ? Icons.arrow_downward : Icons.arrow_upward;
    final label = trade.isSell ? 'SELL' : 'BUY';

    // Форматирование времени: "14:32:05"
    final timeFormat = DateFormat('HH:mm:ss');

    return Container(
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        // Полупрозрачный цвет фона для визуального разделения buy/sell
        color: color.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withValues(alpha: 0.1),
          width: 0.5,
        ),
      ),
      child: Row(
        children: [
          // Иконка направления сделки (стрелка вверх/вниз)
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(icon, color: color, size: 16),
          ),
          const SizedBox(width: 12),

          // Тип и время сделки
          Expanded(
            flex: 2,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  timeFormat.format(trade.time),
                  style: const TextStyle(
                    color: AppTheme.textSecondary,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),

          // Цена сделки
          Expanded(
            flex: 3,
            child: Text(
              '\$${trade.price.toStringAsFixed(2)}',
              style: AppTheme.monoStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: color,
              ),
              textAlign: TextAlign.right,
            ),
          ),

          const SizedBox(width: 8),

          // Объём сделки
          Expanded(
            flex: 2,
            child: Text(
              trade.quantity.toStringAsFixed(5),
              style: AppTheme.monoStyle(
                fontSize: 12,
                color: AppTheme.textSecondary,
              ),
              textAlign: TextAlign.right,
            ),
          ),
        ],
      ),
    );
  }
}
