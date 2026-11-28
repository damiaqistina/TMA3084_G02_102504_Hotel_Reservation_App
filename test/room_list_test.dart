import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/room_list_page.dart';
import 'package:hotel_reservation_app/room_type.dart';

Future<void> pumpRooms(
  WidgetTester tester, {
  RoomPreference preferred = RoomPreference.family,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: RoomListPage(
        preferred: preferred,
        guests: 4,
        checkIn: '28/11/2026',
      ),
    ),
  );
  await tester.pumpAndSettle();
}

List<ExpansionPanel> panels(WidgetTester tester) {
  return tester
      .widget<ExpansionPanelList>(find.byType(ExpansionPanelList))
      .children;
}

void main() {
  testWidgets('preferred room starts expanded and summary shows booking info', (
    tester,
  ) async {
    await pumpRooms(tester, preferred: RoomPreference.family);

    expect(find.text('Choose Your Room'), findsOneWidget);
    expect(find.text('Check-in 28/11/2026'), findsOneWidget);
    expect(find.text('4 guests'), findsOneWidget);
    expect(panels(tester).map((p) => p.isExpanded), [false, false, true]);
  });

  testWidgets('tapping a collapsed header opens that panel', (tester) async {
    await pumpRooms(tester, preferred: RoomPreference.family);

    await tester.tap(find.text('Single Room'));
    await tester.pumpAndSettle();

    expect(panels(tester).map((p) => p.isExpanded), [true, false, true]);
  });
}
