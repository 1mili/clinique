import 'package:flutter_test/flutter_test.dart';
import 'package:clinique_chat/main.dart';

void main() {
  testWidgets('App renders without crash', (WidgetTester tester) async {
    await tester.pumpWidget(const CliniqueChatApp());
    // App shows login screen or auth gate — just verify no crash
    expect(find.byType(CliniqueChatApp), findsOneWidget);
  });
}
