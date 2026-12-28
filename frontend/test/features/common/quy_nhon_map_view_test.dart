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
}
