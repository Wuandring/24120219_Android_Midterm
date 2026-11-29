import 'dart:math' as math;

import '../data/concert_mock_data.dart';
import '../data/seat.dart';
import '../data/zone_section.dart';
import 'camera_transform.dart';
import 'coordinate_transformer.dart';

abstract final class HitTester {
  static final List<(ZoneSection, List<Seat>)> _sectionIndex = [
    for (final section in ConcertMockData.sections)
      (
        section,
        List.unmodifiable(
          ConcertMockData.seats.where((s) => s.sectionId == section.id),
        ),
      ),
  ];

  /// Returns geometry hits regardless of booking status. Caller decides actions.
  /// Uses two-level section bounding-box pruning when testing the venue dataset.
  static Seat? hitTest({
    required Iterable<Seat> seats,
    required WorldPoint screenPoint,
    required CameraTransform camera,
    bool Function(Seat)? isEligible,
  }) {
    final point = CoordinateTransformer.screenToWorld(screenPoint, camera);
    if (identical(seats, ConcertMockData.seats)) {
      for (var i = 0; i < _sectionIndex.length; i++) {
        final (section, blockSeats) = _sectionIndex[i];
        if (!_inRect(section.bounds, point)) continue;
        for (var j = 0; j < blockSeats.length; j++) {
          final seat = blockSeats[j];
          if ((isEligible == null || isEligible(seat)) &&
              contains(seat, point)) {
            return seat;
          }
        }
      }
      return null;
    }
    for (final seat in seats) {
      if ((isEligible == null || isEligible(seat)) && contains(seat, point)) {
        return seat;
      }
    }
    return null;
  }

  static double cornerRadiusFor(SeatShape shape) => switch (shape) {
    SeatShape.circle => 0,
    SeatShape.roundedRectangle => 7.0,
    SeatShape.roundedSquare => 5.0,
  };

  static bool _inRect(WorldRect b, WorldPoint point) {
    final epsilon =
        1e-12 *
        math.max(1.0, math.max(b.left.abs() + b.width, b.top.abs() + b.height));
    return point.x >= b.left - epsilon &&
        point.x <= b.right + epsilon &&
        point.y >= b.top - epsilon &&
        point.y <= b.bottom + epsilon;
  }

  static bool contains(Seat seat, WorldPoint point) {
    final b = seat.bounds;
    // World-unit tolerance only for conversion roundoff, not a touch target halo.
    final epsilon =
        1e-12 *
        math.max(1.0, math.max(b.left.abs() + b.width, b.top.abs() + b.height));
    if (seat.shape == SeatShape.circle) {
      final radius = math.min(b.width, b.height) / 2;
      final dx = point.x - b.centerX;
      final dy = point.y - b.centerY;
      return dx * dx + dy * dy <= (radius + epsilon) * (radius + epsilon);
    }
    if (point.x < b.left - epsilon ||
        point.x > b.right + epsilon ||
        point.y < b.top - epsilon ||
        point.y > b.bottom + epsilon) {
      return false;
    }
    final r = math.min(cornerRadiusFor(seat.shape), math.min(b.width, b.height) / 2);
    final cx = point.x.clamp(b.left + r, b.right - r);
    final dy = point.y - point.y.clamp(b.top + r, b.bottom - r);
    final dx = point.x - cx;
    return dx * dx + dy * dy <= (r + epsilon) * (r + epsilon);
  }
}
