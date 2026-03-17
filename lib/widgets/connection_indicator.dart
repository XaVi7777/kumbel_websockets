import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Анимированный индикатор статуса подключения WebSocket.
///
/// Показывает:
/// - Зелёный пульсирующий круг = подключено
/// - Красный круг = отключено
/// - Жёлтый мигающий круг = подключение...
///
/// Анимация пульсации привлекает внимание пользователя к статусу
/// соединения и делает интерфейс "живым".
class ConnectionIndicator extends StatefulWidget {
  /// Текущий статус: true = подключено
  final bool isConnected;

  /// Идёт ли процесс подключения
  final bool isConnecting;

  const ConnectionIndicator({
    super.key,
    required this.isConnected,
    this.isConnecting = false,
  });

  @override
  State<ConnectionIndicator> createState() => _ConnectionIndicatorState();
}

class _ConnectionIndicatorState extends State<ConnectionIndicator>
    with SingleTickerProviderStateMixin {
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();

    // Анимация пульсации: плавное увеличение и уменьшение
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    );

    _pulseAnimation = Tween<double>(begin: 0.5, end: 1.0).animate(
      CurvedAnimation(
        parent: _pulseController,
        // Curves.easeInOut — плавное начало и конец
        curve: Curves.easeInOut,
      ),
    );

    // repeat(reverse: true) — анимация бесконечно повторяется
    // туда-обратно (пульсирует)
    if (widget.isConnected || widget.isConnecting) {
      _pulseController.repeat(reverse: true);
    }
  }

  @override
  void didUpdateWidget(ConnectionIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Запускаем/останавливаем пульсацию при изменении статуса
    if (widget.isConnected || widget.isConnecting) {
      if (!_pulseController.isAnimating) {
        _pulseController.repeat(reverse: true);
      }
    } else {
      _pulseController.stop();
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // Определяем цвет и текст в зависимости от статуса
    final Color dotColor;
    final String statusText;

    if (widget.isConnecting) {
      dotColor = AppTheme.warning;
      statusText = 'Подключение...';
    } else if (widget.isConnected) {
      dotColor = AppTheme.bullish;
      statusText = 'Подключено';
    } else {
      dotColor = AppTheme.bearish;
      statusText = 'Отключено';
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Пульсирующий круг-индикатор
        AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: dotColor,
                // boxShadow с анимированной opacity создаёт эффект "свечения"
                boxShadow: [
                  BoxShadow(
                    color: dotColor.withValues(
                      alpha: widget.isConnected || widget.isConnecting
                          ? _pulseAnimation.value * 0.6
                          : 0.3,
                    ),
                    blurRadius: 8,
                    spreadRadius: 2,
                  ),
                ],
              ),
            );
          },
        ),
        const SizedBox(width: 8),
        // Текст статуса с плавной анимацией изменения
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 300),
          child: Text(
            statusText,
            key: ValueKey(statusText),
            style: TextStyle(
              color: dotColor,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
