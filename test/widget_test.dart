import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoteward_app/core/di/service_locator.dart';
import 'package:remoteward_app/main.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await setupLocator();
  });

  testWidgets('FeedbackCollectorApp renders LoginScreen when unauthenticated',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FeedbackCollectorApp());
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
