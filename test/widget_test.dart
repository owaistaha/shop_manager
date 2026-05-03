import 'package:flutter_test/flutter_test.dart';
import 'package:shop_manager/main.dart';

void main() {
  testWidgets('App builds', (WidgetTester tester) async {
    await tester.pumpWidget(const ShopManagerApp());
    expect(find.byType(ShopManagerApp), findsOneWidget);
  });
}
