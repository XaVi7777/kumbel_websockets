import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Горизонтальный скроллящийся список для выбора торговой пары.
///
/// Каждая пара — это "чип" (Chip) с анимацией выделения.
/// При выборе пары запускается подключение к соответствующему
/// WebSocket-потоку Binance.
class SymbolSelector extends StatelessWidget {
  /// Список доступных торговых пар
  static const List<Map<String, String>> symbols = [
    {'symbol': 'btcusdt', 'label': 'BTC', 'icon': '₿'},
    {'symbol': 'ethusdt', 'label': 'ETH', 'icon': 'Ξ'},
    {'symbol': 'bnbusdt', 'label': 'BNB', 'icon': '◆'},
    {'symbol': 'solusdt', 'label': 'SOL', 'icon': '◎'},
    {'symbol': 'xrpusdt', 'label': 'XRP', 'icon': '✕'},
    {'symbol': 'dogeusdt', 'label': 'DOGE', 'icon': 'Ð'},
    {'symbol': 'adausdt', 'label': 'ADA', 'icon': '₳'},
    {'symbol': 'dotusdt', 'label': 'DOT', 'icon': '●'},
  ];

  /// Текущий выбранный символ
  final String selectedSymbol;

  /// Callback при выборе нового символа
  final ValueChanged<String> onSymbolSelected;

  const SymbolSelector({
    super.key,
    required this.selectedSymbol,
    required this.onSymbolSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 48,
      // ListView.builder с горизонтальной прокруткой
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: symbols.length,
        itemBuilder: (context, index) {
          final item = symbols[index];
          final isSelected = item['symbol'] == selectedSymbol;

          return Padding(
            padding: const EdgeInsets.only(right: 8),
            child: _SymbolChip(
              symbol: item['symbol']!,
              label: item['label']!,
              icon: item['icon']!,
              isSelected: isSelected,
              onTap: () => onSymbolSelected(item['symbol']!),
            ),
          );
        },
      ),
    );
  }
}

/// Отдельный "чип" торговой пары с анимацией.
///
/// AnimatedContainer обеспечивает плавный переход между
/// состояниями "выбран" и "не выбран":
/// - Меняется фон (прозрачный → акцентный)
/// - Меняется рамка
/// - Меняется масштаб (через AnimatedScale)
class _SymbolChip extends StatelessWidget {
  final String symbol;
  final String label;
  final String icon;
  final bool isSelected;
  final VoidCallback onTap;

  const _SymbolChip({
    required this.symbol,
    required this.label,
    required this.icon,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // AnimatedScale — плавное масштабирование при выборе
      child: AnimatedScale(
        scale: isSelected ? 1.05 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            // Плавная смена фона
            color: isSelected
                ? AppTheme.accent.withValues(alpha: 0.15)
                : AppTheme.surface,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: isSelected
                  ? AppTheme.accent.withValues(alpha: 0.5)
                  : AppTheme.border,
              width: isSelected ? 1.5 : 0.5,
            ),
            // Свечение для выбранного элемента
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: AppTheme.accent.withValues(alpha: 0.2),
                      blurRadius: 12,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Символ криптовалюты (₿, Ξ, и т.д.)
              Text(
                icon,
                style: TextStyle(
                  fontSize: 16,
                  color: isSelected ? AppTheme.accent : AppTheme.textSecondary,
                ),
              ),
              const SizedBox(width: 6),
              // Название (BTC, ETH, и т.д.)
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppTheme.accent : AppTheme.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
