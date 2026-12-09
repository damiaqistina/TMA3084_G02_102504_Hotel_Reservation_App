import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/booking_form_page.dart';
import 'package:integration_test/integration_test.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('End-to-end booking form and map navigation flow', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: BookingFormPage(enableCloud: false)),
    );
    await tester.pumpAndSettle();

    // Enter guest details
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Guest name'),
      'Damia Qistina',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone number'),
      '0123456789',
    );

    // Navigate to Hotel Map & GPS screen
    await tester.ensureVisible(find.text('View Hotel Map & GPS'));
    await tester.tap(find.text('View Hotel Map & GPS'));
    await tester.pumpAndSettle();

    expect(find.text('Hotel Map & GPS'), findsOneWidget);
    expect(find.text('FCSIT, UNIMAS'), findsOneWidget);
  });
}
