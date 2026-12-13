import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:remoeward_app/core/di/service_locator.dart';
import 'package:remoeward_app/main.dart';

void main() {
  setUp(() async {
    await sl.reset();
    await setupServiceLocator();
  });

  testWidgets('FeedbackCollectorApp renders LoginScreen when unauthenticated',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FeedbackCollectorApp());
    await tester.pumpAndSettle();

    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
