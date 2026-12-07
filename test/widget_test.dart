import 'package:flutter_test/flutter_test.dart';
import 'package:monitoring_rs_mesra/main.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    await tester.pumpWidget(const MonitoringRsMesraApp());
    expect(find.byType(MonitoringRsMesraApp), findsOneWidget);
  });
}
