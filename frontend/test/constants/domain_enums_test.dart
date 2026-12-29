import 'package:flutter_mvvm_riverpod/constants/domain_enums.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('UserRole', () {
    test('round-trips API values and has Vietnamese labels', () {
      expect(UserRole.values.length, 3);
      for (final role in UserRole.values) {
        expect(UserRole.fromApiValue(role.apiValue), role);
        expect(UserRole.tryFromApiValue(role.apiValue), role);
        expect(role.label.trim(), isNotEmpty);
      }
      expect(UserRole.tryFromApiValue('invalid'), isNull);
    });
  });

  group('ReportStatus', () {
    test('contains all 8 backend-aligned statuses', () {
      expect(ReportStatus.values.length, 8);
      const expectedApiValues = [
        'PENDING',
        'IN_PROGRESS',
        'PENDING_VERIFICATION',
        'RESOLVED',
        'CLOSED',
        'REOPENED',
        'REJECTED',
        'CANCELLED',
      ];
      expect(
        ReportStatus.values.map((e) => e.apiValue).toList(),
        expectedApiValues,
      );
      for (final status in ReportStatus.values) {
        expect(ReportStatus.fromApiValue(status.apiValue), status);
        expect(status.label.trim(), isNotEmpty);
      }
    });
  });

  group('ReportPriority', () {
    test('round-trips LOW, MEDIUM, HIGH', () {
      expect(
        ReportPriority.values.map((e) => e.apiValue).toList(),
        ['LOW', 'MEDIUM', 'HIGH'],
      );
      for (final priority in ReportPriority.values) {
        expect(ReportPriority.fromApiValue(priority.apiValue), priority);
        expect(priority.label.trim(), isNotEmpty);
      }
    });
  });

  group('AgencyCode', () {
    test('contains all 7 Quy Nhon agency codes including RESCUE', () {
      expect(AgencyCode.values.length, 7);
      expect(
        AgencyCode.values.map((e) => e.apiValue).toList(),
        [
          'ENV',
          'TRAFFIC',
          'LIGHTING',
          'WATER',
          'GREENERY',
          'URBAN_ORDER',
          'RESCUE',
        ],
      );
      for (final code in AgencyCode.values) {
        expect(AgencyCode.fromApiValue(code.apiValue), code);
        expect(code.label.trim(), isNotEmpty);
      }
    });
  });
}
