import 'package:flutter/cupertino.dart';

import '../theme/shop_colors.dart';
import '../theme/shop_text_styles.dart';

void showShopToast(BuildContext context, String message, {Color? background}) {
  final overlay = Overlay.of(context);

  final entry = OverlayEntry(
    builder: (context) => _ShopToastOverlay(
      message: message,
      background: background ?? ShopColors.card,
    ),
  );

  overlay.insert(entry);
  Future.delayed(const Duration(seconds: 2), entry.remove);
}

class _ShopToastOverlay extends StatelessWidget {
  const _ShopToastOverlay({required this.message, required this.background});

  final String message;
  final Color background;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: IgnorePointer(
        child: TweenAnimationBuilder<double>(
          duration: const Duration(milliseconds: 250),
          tween: Tween(begin: 0, end: 1),
          builder: (context, value, child) {
            return Opacity(
              opacity: value,
              child: Transform.translate(
                offset: Offset(0, (1 - value) * 20),
                child: child,
              ),
            );
          },
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              margin: const EdgeInsets.only(bottom: 48),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.circular(50),
                boxShadow: [
                  BoxShadow(
                    color: ShopColors.accent.withValues(alpha: 0.2),
                    blurRadius: 16,
                  ),
                ],
              ),
              child: Text(
                message,
                style: ShopTextStyles.body(size: 13, weight: FontWeight.w600),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
