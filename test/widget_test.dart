import 'package:flutter_test/flutter_test.dart';

import 'package:kumbel_websockets/main.dart';

void main() {
  testWidgets('App builds without errors', (WidgetTester tester) async {
    await tester.pumpWidget(const CryptoLiveApp());
    expect(find.text('CryptoLive'), findsOneWidget);
  });
}
