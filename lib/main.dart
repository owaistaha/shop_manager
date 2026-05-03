import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/shop_theme.dart';
import 'router.dart';

void main() {
  runApp(const ProviderScope(child: ShopManagerApp()));
}

class ShopManagerApp extends StatelessWidget {
  const ShopManagerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return CupertinoApp.router(
      title: 'Shop Manager',
      debugShowCheckedModeBanner: false,
      theme: ShopTheme.data(),
      routerConfig: appRouter,
    );
  }
}
