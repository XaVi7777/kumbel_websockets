import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Виджет для отображения цены с анимацией изменения.
///
/// Когда цена меняется, виджет:
/// 1. Плавно меняет цвет текста (зелёный при росте, красный при падении)
/// 2. Показывает "вспышку" (flash) — фон подсвечивается на мгновение
/// 3. Плавно анимирует переход между значениями
///
/// Используем AnimatedSwitcher + собственную анимацию цвета.
class PriceDisplay extends StatefulWidget {
  /// Текущая цена для отображения
  final double price;

  /// Размер шрифта
  final double fontSize;

  /// Показывать ли символ валюты ($)
  final bool showCurrency;

  const PriceDisplay({
    super.key,
    required this.price,
    this.fontSize = 32,
    this.showCurrency = true,
  });

  @override
  State<PriceDisplay> createState() => _PriceDisplayState();
}

class _PriceDisplayState extends State<PriceDisplay>
    with SingleTickerProviderStateMixin {
  /// AnimationController управляет анимацией "вспышки" при изменении цены.
  ///
  /// SingleTickerProviderStateMixin — миксин, который предоставляет
  /// Ticker для анимации. Ticker — это источник "тиков" (вызовов),
  /// синхронизированных с частотой обновления экрана (обычно 60fps).
  late AnimationController _flashController;

  /// Анимация цвета фона для эффекта "вспышки"
  late Animation<Color?> _flashAnimation;

  /// Предыдущая цена — нужна для определения направления изменения
  double _previousPrice = 0;

  /// Направление последнего изменения цены
  bool _isUp = true;

  @override
  void initState() {
    super.initState();
    _previousPrice = widget.price;

    // Создаём контроллер анимации длительностью 600мс
    _flashController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this, // vsync привязывает анимацию к частоте обновления экрана
    );

    // ColorTween создаёт плавный переход между двумя цветами.
    // CurvedAnimation добавляет кривую замедления (easeOut),
    // чтобы вспышка быстро появлялась и медленно исчезала.
    _flashAnimation = ColorTween(
      begin: AppTheme.bullish.withValues(alpha: 0.3),
      end: Colors.transparent,
    ).animate(CurvedAnimation(
      parent: _flashController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void didUpdateWidget(PriceDisplay oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Проверяем, изменилась ли цена
    if (oldWidget.price != widget.price) {
      // Определяем направление: цена выросла или упала
      final newIsUp = widget.price > _previousPrice;
      _previousPrice = widget.price;

      // ЗАЩИТА ОТ МЕРЦАНИЯ:
      // Запускаем flash-анимацию ТОЛЬКО если:
      // 1. Предыдущая анимация уже завершилась (не накладываем)
      // 2. Или направление изменилось (было вверх → стало вниз)
      //
      // Без этой проверки при 5 обновлениях в секунду анимация
      // постоянно сбрасывается (forward(from: 0)), создавая мерцание.
      final directionChanged = newIsUp != _isUp;
      _isUp = newIsUp;

      if (!_flashController.isAnimating || directionChanged) {
        _flashAnimation = ColorTween(
          begin: (_isUp ? AppTheme.bullish : AppTheme.bearish)
              .withValues(alpha: 0.15),
          end: Colors.transparent,
        ).animate(CurvedAnimation(
          parent: _flashController,
          curve: Curves.easeOut,
        ));

        _flashController.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    // ВАЖНО: всегда освобождаем AnimationController!
    // Если забыть — будет утечка памяти и ошибка:
    // "AnimationController was disposed while still being used"
    _flashController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Форматируем цену: добавляем разделитель тысяч и 2 знака после запятой
    final formattedPrice = _formatPrice(widget.price);

    // AnimatedBuilder перестраивает виджет при каждом тике анимации.
    // Это эффективнее, чем перестраивать весь State через setState().
    return AnimatedBuilder(
      animation: _flashAnimation,
      builder: (context, child) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            // Фоновый цвет анимируется от яркого к прозрачному
            color: _flashAnimation.value,
            borderRadius: BorderRadius.circular(12),
          ),
          child: child,
        );
      },
      // child передаётся в builder — это оптимизация,
      // чтобы не пересоздавать текст при каждом тике анимации.
      // Текст обновляется только при изменении цены (через AnimatedSwitcher).
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        // transitionBuilder определяет как новое значение "входит" в виджет
        transitionBuilder: (child, animation) {
          return FadeTransition(opacity: animation, child: child);
        },
        child: Text(
          '${widget.showCurrency ? '\$ ' : ''}$formattedPrice',
          // key нужен AnimatedSwitcher чтобы понять,
          // что виджет изменился и нужна анимация
          key: ValueKey(formattedPrice),
          style: AppTheme.monoStyle(
            fontSize: widget.fontSize,
            fontWeight: FontWeight.w700,
            color: AppTheme.textPrimary,
          ),
        ),
      ),
    );
  }

  /// Форматирование цены с разделителями тысяч.
  /// 43250.10 → "43,250.10"
  String _formatPrice(double price) {
    // Для крупных цен (> $1) — 2 знака после запятой
    // Для мелких цен (< $1) — до 6 знаков (альткоины)
    final decimals = price >= 1 ? 2 : 6;
    final parts = price.toStringAsFixed(decimals).split('.');

    // Добавляем разделитель тысяч (запятую) в целую часть
    final intPart = parts[0].replaceAllMapped(
      RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
      (match) => '${match[1]},',
    );

    return '$intPart.${parts[1]}';
  }
}
