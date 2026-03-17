import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Мини-график цены в реальном времени.
///
/// Отображает последние N точек цены в виде линейного графика
/// с градиентной заливкой снизу. График обновляется в реальном
/// времени по мере поступления новых сделок через WebSocket.
///
/// Использует библиотеку fl_chart — одну из лучших
/// библиотек для графиков во Flutter.
class MiniChart extends StatelessWidget {
  /// Список точек цены (от старых к новым)
  final List<double> prices;

  /// Растёт ли цена (влияет на цвет)
  final bool isPositive;

  const MiniChart({
    super.key,
    required this.prices,
    required this.isPositive,
  });

  @override
  Widget build(BuildContext context) {
    // Если данных мало — показываем заглушку
    if (prices.length < 2) {
      return Container(
        height: 200,
        decoration: BoxDecoration(
          color: AppTheme.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppTheme.border, width: 0.5),
        ),
        child: const Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: AppTheme.accent,
                ),
              ),
              SizedBox(height: 12),
              Text(
                'Загрузка графика...',
                style: TextStyle(
                  color: AppTheme.textSecondary,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final color = AppTheme.priceColor(isPositive);

    // Преобразуем список цен в точки для графика.
    // FlSpot(x, y) — x = индекс, y = цена
    final spots = prices
        .asMap()
        .entries
        .map((e) => FlSpot(e.key.toDouble(), e.value))
        .toList();

    // Находим мин/макс для настройки осей
    final minPrice = prices.reduce((a, b) => a < b ? a : b);
    final maxPrice = prices.reduce((a, b) => a > b ? a : b);
    // Добавляем отступ 0.1% сверху и снизу, чтобы линия не касалась краёв
    final padding = (maxPrice - minPrice) * 0.1;

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppTheme.border, width: 0.5),
      ),
      child: LineChart(
        // LineChartData — основная конфигурация графика
        LineChartData(
          // Диапазон осей
          minX: 0,
          maxX: (prices.length - 1).toDouble(),
          minY: minPrice - padding,
          maxY: maxPrice + padding,

          // Убираем сетку и рамку — чистый минималистичный вид
          gridData: const FlGridData(show: false),
          borderData: FlBorderData(show: false),
          titlesData: const FlTitlesData(show: false),

          // Убираем интерактивность (тач-подсказки)
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => AppTheme.surface,
              getTooltipItems: (spots) {
                return spots.map((spot) {
                  return LineTooltipItem(
                    '\$${spot.y.toStringAsFixed(2)}',
                    AppTheme.monoStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                      color: color,
                    ),
                  );
                }).toList();
              },
            ),
          ),

          // Настройка линии графика
          lineBarsData: [
            LineChartBarData(
              spots: spots,
              // Сглаживание линии (кривая Безье)
              isCurved: true,
              curveSmoothness: 0.3,
              // Цвет линии
              color: color,
              // Толщина линии
              barWidth: 2.5,
              // Убираем точки на линии
              dotData: const FlDotData(show: false),
              // Градиентная заливка под линией
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  colors: [
                    color.withValues(alpha: 0.3),
                    color.withValues(alpha: 0.05),
                    color.withValues(alpha: 0.0),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ],
        ),
        // ВАЖНО: отключаем анимацию перерисовки!
        //
        // При частых обновлениях (5 раз/сек) анимация графика
        // вызывает мерцание: каждый новый набор точек "плавно"
        // переходит в следующий, но переходы накладываются друг на друга.
        //
        // Duration.zero = мгновенная перерисовка без анимации.
        // График всё равно выглядит "живым", потому что данные
        // обновляются каждые 200мс и линия плавно сдвигается.
        duration: Duration.zero,
      ),
    );
  }
}
