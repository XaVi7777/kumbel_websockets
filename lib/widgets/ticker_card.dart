import 'package:flutter/material.dart';

import '../models/ticker_model.dart';
import '../theme/app_theme.dart';

/// Карточка с информацией о тикере (сводка за 24 часа).
///
/// Отображает:
/// - Изменение цены за 24ч (в % и абсолютное)
/// - Максимум и минимум за 24ч
/// - Объём торгов за 24ч
///
/// Карточка анимирована:
/// - Плавное обновление значений через AnimatedSwitcher
/// - Анимация цвета фона в зависимости от направления цены
class TickerCard extends StatelessWidget {
  /// Данные тикера
  final TickerModel ticker;

  const TickerCard({super.key, required this.ticker});

  @override
  Widget build(BuildContext context) {
    // Определяем стиль в зависимости от направления цены
    final isPositive = ticker.isPositive;
    final color = AppTheme.priceColor(isPositive);
    final changeIcon = isPositive ? Icons.trending_up : Icons.trending_down;
    final changeSign = isPositive ? '+' : '';

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border, width: 0.5),
        // Тонкая тень для глубины
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: 0.05),
            blurRadius: 20,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // === Верхняя часть: изменение за 24ч ===
          AnimatedContainer(
            duration: const Duration(milliseconds: 500),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              // AnimatedContainer плавно анимирует изменение цвета фона
              color: color.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(changeIcon, color: color, size: 20),
                const SizedBox(width: 8),
                // AnimatedSwitcher для плавной смены текста
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: Text(
                    '$changeSign${ticker.priceChangePercent.toStringAsFixed(2)}%',
                    key: ValueKey(ticker.priceChangePercent.toStringAsFixed(2)),
                    style: AppTheme.monoStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: color,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '($changeSign${ticker.priceChange.toStringAsFixed(2)})',
                  style: AppTheme.monoStyle(
                    fontSize: 12,
                    color: color.withValues(alpha: 0.7),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),

          // === Нижняя часть: High / Low / Volume ===
          Row(
            children: [
              // Максимальная цена за 24ч
              _StatItem(
                label: '24ч Макс',
                value: '\$${ticker.highPrice.toStringAsFixed(2)}',
                icon: Icons.arrow_upward_rounded,
                color: AppTheme.bullish,
              ),
              // Разделитель
              Container(
                height: 40,
                width: 1,
                color: AppTheme.border,
              ),
              // Минимальная цена за 24ч
              _StatItem(
                label: '24ч Мин',
                value: '\$${ticker.lowPrice.toStringAsFixed(2)}',
                icon: Icons.arrow_downward_rounded,
                color: AppTheme.bearish,
              ),
              // Разделитель
              Container(
                height: 40,
                width: 1,
                color: AppTheme.border,
              ),
              // Объём торгов
              _StatItem(
                label: 'Объём',
                value: _formatVolume(ticker.quoteVolume),
                icon: Icons.bar_chart_rounded,
                color: AppTheme.accent,
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Форматирование объёма в читаемый вид:
  /// 1500000000 → "1.50B"
  /// 534000000 → "534.00M"
  /// 1200000 → "1.20M"
  String _formatVolume(double volume) {
    if (volume >= 1e9) {
      return '${(volume / 1e9).toStringAsFixed(2)}B';
    } else if (volume >= 1e6) {
      return '${(volume / 1e6).toStringAsFixed(2)}M';
    } else if (volume >= 1e3) {
      return '${(volume / 1e3).toStringAsFixed(1)}K';
    }
    return volume.toStringAsFixed(2);
  }
}

/// Элемент статистики (High / Low / Volume).
///
/// Выделен в отдельный виджет для переиспользования
/// и чистоты кода (принцип Single Responsibility).
class _StatItem extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final Color color;

  const _StatItem({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          // Иконка
          Icon(icon, color: color, size: 16),
          const SizedBox(height: 4),
          // Подпись (High / Low / Volume)
          Text(
            label,
            style: const TextStyle(
              color: AppTheme.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 2),
          // Значение
          Text(
            value,
            style: AppTheme.monoStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
