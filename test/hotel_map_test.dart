import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';

void main() {
  testWidgets('HotelMapPage renders FCSIT center, controls, and hotel cards', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: HotelMapPage(enableCloud: false)),
    );
    await tester.pump();

    expect(find.text('Hotel Map & GPS'), findsOneWidget);
    expect(find.text('FCSIT, UNIMAS'), findsOneWidget);
    expect(find.text('Roxy Hotel Aiman'), findsOneWidget);
    expect(find.text('Samarahan Inn'), findsOneWidget);
    expect(find.text('Locate me'), findsOneWidget);

    // Tap zoom in, zoom out, rotate, and center controls
    await tester.tap(find.byTooltip('Zoom in'));
    await tester.pump();
    await tester.tap(find.byTooltip('Zoom out'));
    await tester.pump();
    await tester.tap(find.byTooltip('Rotate 45° clockwise'));
    await tester.pump();
    await tester.tap(find.byTooltip('Center on FCSIT, UNIMAS'));
    await tester.pump();
  });
}
