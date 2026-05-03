import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_spacing.dart';
import '../theme/shop_text_styles.dart';

class ShopButton extends StatefulWidget {
  const ShopButton({
    super.key,
    required this.label,
    this.onTap,
    this.isPrimary = true,
    this.isLoading = false,
    this.height,
  });

  final String label;
  final VoidCallback? onTap;
  final bool isPrimary;
  final bool isLoading;
  final double? height;

  @override
  State<ShopButton> createState() => _ShopButtonState();
}

class _ShopButtonState extends State<ShopButton> {
  bool _pressed = false;

  void _handleTapDown(TapDownDetails details) {
    if (widget.onTap == null || widget.isLoading) return;
    setState(() => _pressed = true);
  }

  void _handleTapCancel() {
    if (!_pressed) return;
    setState(() => _pressed = false);
  }

  void _handleTap() {
    if (widget.onTap == null || widget.isLoading) return;
    widget.onTap?.call();
    setState(() => _pressed = false);
  }

  @override
  Widget build(BuildContext context) {
    final background = widget.isPrimary ? ShopColors.accent : ShopColors.card;
    final foreground = widget.isPrimary
        ? ShopColors.textPrimary
        : ShopColors.textSecondary;

    return GestureDetector(
      onTapDown: _handleTapDown,
      onTapCancel: _handleTapCancel,
      onTap: _handleTap,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 140),
        scale: _pressed ? 0.96 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: widget.height ?? 54,
          padding: const EdgeInsets.symmetric(horizontal: ShopSpacing.x3),
          decoration: BoxDecoration(
            color: background,
            borderRadius: BorderRadius.circular(widget.isPrimary ? 50 : 14),
            boxShadow: widget.isPrimary
                ? [
                    BoxShadow(
                      color: ShopColors.accent.withValues(alpha: 0.2),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: widget.isLoading
              ? const CupertinoActivityIndicator(color: ShopColors.textPrimary)
              : Text(
                  widget.label,
                  style: ShopTextStyles.body(
                    size: 15,
                    weight: FontWeight.w700,
                  ).copyWith(color: foreground),
                ),
        ),
      ),
    );
  }
}
