import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:geolocator/geolocator.dart';
import 'package:hotel_reservation_app/hotel_map_page.dart';

class _DeniedLocationPlatform extends GeolocatorPlatform {
  _DeniedLocationPlatform(this.permission);

  final LocationPermission permission;

  @override
  Future<bool> isLocationServiceEnabled() async => true;

  @override
  Future<LocationPermission> checkPermission() async => permission;

  @override
  Future<LocationPermission> requestPermission() async => permission;
}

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

  for (final permission in [
    LocationPermission.denied,
    LocationPermission.deniedForever,
  ]) {
    testWidgets('shows location-off message for $permission', (
      WidgetTester tester,
    ) async {
      final originalPlatform = GeolocatorPlatform.instance;
      GeolocatorPlatform.instance = _DeniedLocationPlatform(permission);
      addTearDown(() => GeolocatorPlatform.instance = originalPlatform);

      await tester.pumpWidget(
        const MaterialApp(home: HotelMapPage(enableCloud: false)),
      );
      await tester.pump();

      await tester.tap(find.byTooltip('Locate me and find nearest hotel'));
      await tester.pump();

      expect(
        find.text(
          'Location permission is off. Enable location access to use Locate me '
          'and find the nearest hotel.',
        ),
        findsOneWidget,
      );
      expect(find.text('FCSIT, UNIMAS'), findsOneWidget);
      expect(find.text('Roxy Hotel Aiman'), findsOneWidget);
      expect(find.text('Samarahan Inn'), findsOneWidget);
      expect(find.byTooltip('Focus on Roxy Hotel Aiman'), findsOneWidget);
    });
  }
}
