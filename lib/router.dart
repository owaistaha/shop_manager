import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';

import 'core/widgets/shop_shell.dart';
import 'features/dashboard/dashboard_screen.dart';
import 'features/items/items_screen.dart';
import 'features/ledger/ledger_detail_screen.dart';
import 'features/ledger/ledger_screen.dart';
import 'features/orders/new_order_screen.dart';
import 'features/orders/order_detail_screen.dart';
import 'features/orders/orders_screen.dart';
import 'features/reports/reports_screen.dart';
import 'features/settings/settings_screen.dart';

final appRouter = GoRouter(
  initialLocation: '/dashboard',
  routes: [
    ShellRoute(
      builder: (context, state, child) {
        final index = _indexForLocation(state.uri.path);
        return ShopShell(
          child: child,
          currentIndex: index,
          onSelect: (value) => context.go(_locationForIndex(value)),
        );
      },
      routes: [
        GoRoute(
          path: '/dashboard',
          pageBuilder: (context, state) =>
              _slidePage(state, const DashboardScreen()),
        ),
        GoRoute(
          path: '/items',
          pageBuilder: (context, state) =>
              _slidePage(state, const ItemsScreen()),
        ),
        GoRoute(
          path: '/orders',
          pageBuilder: (context, state) =>
              _slidePage(state, const OrdersScreen()),
        ),
        GoRoute(
          path: '/ledger',
          pageBuilder: (context, state) =>
              _slidePage(state, const LedgerScreen()),
        ),
        GoRoute(
          path: '/reports',
          pageBuilder: (context, state) =>
              _slidePage(state, const ReportsScreen()),
        ),
      ],
    ),
    GoRoute(
      path: '/orders/new',
      pageBuilder: (context, state) {
        final isSale = state.uri.queryParameters['sale'] != 'false';
        return _slidePage(state, NewOrderScreen(isSale: isSale));
      },
    ),
    GoRoute(
      path: '/orders/:id',
      pageBuilder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);
        return _slidePage(state, OrderDetailScreen(orderId: id));
      },
    ),
    GoRoute(
      path: '/ledger/:id',
      pageBuilder: (context, state) {
        final id = int.parse(state.pathParameters['id']!);
        return _slidePage(state, LedgerDetailScreen(customerId: id));
      },
    ),
    GoRoute(
      path: '/settings',
      pageBuilder: (context, state) =>
          _slidePage(state, const SettingsScreen()),
    ),
  ],
);

int _indexForLocation(String location) {
  if (location.startsWith('/items')) return 1;
  if (location.startsWith('/orders')) return 2;
  if (location.startsWith('/ledger')) return 3;
  if (location.startsWith('/reports')) return 4;
  return 0;
}

String _locationForIndex(int index) {
  switch (index) {
    case 1:
      return '/items';
    case 2:
      return '/orders';
    case 3:
      return '/ledger';
    case 4:
      return '/reports';
    default:
      return '/dashboard';
  }
}

CustomTransitionPage<void> _slidePage(GoRouterState state, Widget child) {
  return CustomTransitionPage<void>(
    key: state.pageKey,
    child: child,
    transitionsBuilder: (context, animation, secondaryAnimation, child) {
      final tween = Tween(
        begin: const Offset(0.08, 0),
        end: Offset.zero,
      ).chain(CurveTween(curve: Curves.easeOutQuint));
      return SlideTransition(
        position: animation.drive(tween),
        child: FadeTransition(opacity: animation, child: child),
      );
    },
  );
}
