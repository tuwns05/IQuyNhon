import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_mvvm_riverpod/constants/app_strings.dart';
import 'package:flutter_mvvm_riverpod/features/common/ui/widgets/quy_nhon_map_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  test('isWithinQuyNhonBounds accepts Quy Nhon and rejects other cities', () {
    expect(isWithinQuyNhonBounds(13.7820, 109.2197), isTrue);
    expect(isWithinQuyNhonBounds(21.0285, 105.8542), isFalse); // Hanoi
    expect(isWithinQuyNhonBounds(10.8231, 106.6297), isFalse); // HCMC
  });

  test('clampToQuyNhonBounds clamps outside coordinates to Quy Nhon box', () {
    final clamped = clampToQuyNhonBounds(const LatLng(21.0285, 105.8542));
    expect(clamped.latitude, kQuyNhonNortheast.latitude);
    expect(clamped.longitude, kQuyNhonSouthwest.longitude);
  });

  test('clusterMapPins groups nearby pins when zoomed out and separates when zoomed in',
      () {
    final pins = [
      const ReportMapPin(
        id: '1',
        position: LatLng(13.7790, 109.2330),
        title: 'Sự cố A',
        isUrgent: true,
      ),
      const ReportMapPin(
        id: '2',
        position: LatLng(13.7795, 109.2334),
        title: 'Sự cố B',
      ),
      const ReportMapPin(
        id: '3',
        position: LatLng(13.8520, 109.2750),
        title: 'Sự cố C xa hơn',
      ),
    ];

    final zoomedOut = clusterMapPins(pins, 12.0);
    expect(zoomedOut.length, 2);
    final mergedCluster = zoomedOut.firstWhere((c) => c.isCluster);
    expect(mergedCluster.pins.length, 2);
    expect(mergedCluster.hasUrgent, isTrue);

    final zoomedIn = clusterMapPins(pins, 16.0);
    expect(zoomedIn.length, 3);
    expect(zoomedIn.every((c) => !c.isCluster), isTrue);
  });

  testWidgets('renders FlutterMap with pin markers and handles tap',
      (tester) async {
    String? tappedId;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuyNhonMapView(
            enableTiles: false,
            pins: [
              ReportMapPin(
                id: 'demo-001',
                position: kQuyNhonCenter,
                title: 'Hố ga mất nắp',
                isUrgent: true,
                onTap: () => tappedId = 'demo-001',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.byType(FlutterMap), findsOneWidget);
    expect(find.text(AppStrings.mapOsmAttribution), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('pin-demo-001')));
    await tester.pump();
    expect(tappedId, 'demo-001');
  });

  testWidgets('renders cluster badge when multiple nearby pins are zoomed out',
      (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: QuyNhonMapView(
            enableTiles: false,
            initialZoom: 12.0,
            pins: [
              ReportMapPin(
                id: '1',
                position: LatLng(13.7790, 109.2330),
                title: 'Sự cố 1',
              ),
              ReportMapPin(
                id: '2',
                position: LatLng(13.7792, 109.2332),
                title: 'Sự cố 2',
              ),
            ],
          ),
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget);
  });
}
