import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:concert_seat_map/main.dart';
import 'package:concert_seat_map/data/concert_mock_data.dart';
import 'package:concert_seat_map/data/seat.dart';
import 'package:concert_seat_map/engine/coordinate_transformer.dart';
import 'package:concert_seat_map/state/filter_state.dart';
import 'package:concert_seat_map/ui/canvas/interactive_seat_canvas.dart';
import 'package:concert_seat_map/ui/canvas/seat_map_paint_cache.dart';
import 'package:concert_seat_map/ui/canvas/seat_map_painter.dart';
import 'package:concert_seat_map/ui/widgets/legend_panel.dart';

void main() {
  Finder key(String id) => find.byKey(ValueKey(id));
  InteractiveSeatCanvas canvas(WidgetTester t) =>
      t.widget(find.byType(InteractiveSeatCanvas));

  Future<void> open(WidgetTester t, [Size size = const Size(390, 844)]) async {
    await t.binding.setSurfaceSize(size);
    await t.pumpWidget(const ConcertApp());
    await t.pumpAndSettle();
  }

  Future<void> close(WidgetTester t) async {
    await t.pumpWidget(const SizedBox());
    await t.binding.setSurfaceSize(null);
  }

  Offset seatScreenPoint(WidgetTester t, Seat seat) {
    final p = CoordinateTransformer.worldToScreen(
      WorldPoint(seat.bounds.centerX, seat.bounds.centerY),
      canvas(t).camera.value,
    );
    return t.getTopLeft(key('seat-canvas-gestures')) + Offset(p.x, p.y);
  }

  testWidgets(
    'floating SnackBar stays above Bottom Sheet and non-blocking Legend allows Canvas taps',
    (t) async {
      await open(t);
      await t.tap(key('show-legend'));
      await t.pumpAndSettle();
      expect(find.byType(LegendPanel), findsOneWidget);

      // Left-side seat stays tappable while floating Legend card is open.
      final available = ConcertMockData.seats.firstWhere(
        (s) => s.id.startsWith('ST-L') && s.status == SeatStatus.available,
      );
      await t.tapAt(seatScreenPoint(t, available));
      await t.pump();
      expect(canvas(t).mapController.selectedSeatIds, {available.id});

      final booked = ConcertMockData.seats.firstWhere(
        (s) => s.id.startsWith('SD-L') && s.status == SeatStatus.booked,
      );
      await t.tapAt(seatScreenPoint(t, booked));
      await t.pump();
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        t.widget<SnackBar>(find.byType(SnackBar)).behavior,
        SnackBarBehavior.floating,
      );
      final snackCard = find
          .descendant(
            of: find.byType(SnackBar),
            matching: find.byType(Material),
          )
          .last;
      final snackRect = t.getRect(snackCard);
      final sheetRect = t.getRect(key('ticket-drag-handle'));
      expect(snackRect.bottom, lessThanOrEqualTo(sheetRect.top));
      expect(t.takeException(), isNull);
      await close(t);
    },
  );

  testWidgets(
    'inertial pan fling coasts smoothly after swipe and stops immediately on touch',
    (t) async {
      await open(t, const Size(844, 390));
      final c = canvas(t).camera;
      c.value = c.zoomTarget(2.5, const Offset(422, 195));
      await t.pump();

      await t.fling(
        key('seat-canvas-gestures'),
        const Offset(-160, 0),
        1400,
      );
      await t.pump();
      final atRelease = c.value.tx;
      await t.pump(const Duration(milliseconds: 120));
      final midCoast = c.value.tx;
      expect(midCoast, lessThan(atRelease));

      // Touching down stops remaining momentum immediately.
      final g = await t.startGesture(const Offset(200, 195));
      await t.pump(const Duration(milliseconds: 200));
      expect(c.value.tx, closeTo(midCoast, 1e-6));
      await g.up();
      await t.pumpAndSettle();
      expect(c.value, c.viewport!.clamp(c.value));
      expect(t.takeException(), isNull);
      await close(t);
    },
  );

  testWidgets(
    'mock booking transitions selected seats to booked state across Canvas, Sheet and Filters',
    (t) async {
      await open(t);
      final map = canvas(t).mapController;
      final picks = ConcertMockData.seats
          .where((s) => s.status == SeatStatus.available)
          .take(2)
          .toList();
      for (final s in picks) {
        map.toggleSeat(s.id);
      }
      await t.pump();
      await t.tap(key('toggle-ticket-sheet'));
      await t.pumpAndSettle();
      expect(key('confirm-mock-booking'), findsOneWidget);

      await t.tap(key('confirm-mock-booking'));
      await t.pumpAndSettle();
      expect(map.selectedCount, 0);
      expect(map.sessionBookedSeatIds, picks.map((s) => s.id).toSet());

      final painter = t
          .widgetList<CustomPaint>(find.byType(CustomPaint))
          .map((w) => w.painter)
          .whereType<SeatMapPainter>()
          .single;
      for (final s in picks) {
        expect(painter.visualState(s), SeatVisualState.booked);
      }
      map.setStatusFilter(SeatFilterStatus.booked);
      await t.pump();
      expect(map.matchedCount, 54);
      expect(t.takeException(), isNull);
      await close(t);
    },
  );

  testWidgets(
    'RestorationMixin recovers selections, mock bookings, filters and legend after process death',
    (t) async {
      await t.binding.setSurfaceSize(const Size(390, 844));
      await t.pumpWidget(const ConcertApp());
      await t.pumpAndSettle();

      final available = ConcertMockData.seats
          .where((s) => s.status == SeatStatus.available)
          .take(3)
          .toList();
      var map = canvas(t).mapController;
      map.toggleSeat(available[0].id);
      map.confirmBooking();
      map.toggleSeat(available[1].id);
      map.toggleSeat(available[2].id);
      map.setZoneFilter(SeatZone.vip);
      map.setSearchQuery('VP-C');
      await t.tap(key('show-legend'));
      await t.pumpAndSettle();

      await t.restartAndRestore();
      await t.pumpAndSettle();

      map = canvas(t).mapController;
      expect(map.sessionBookedSeatIds, {available[0].id});
      expect(map.selectedSeatIds, {available[1].id, available[2].id});
      expect(map.filters.zone, SeatZone.vip);
      expect(map.filters.query, 'VP-C');
      expect(find.byType(LegendPanel), findsOneWidget);
      expect(t.takeException(), isNull);
      await close(t);
    },
  );

  testWidgets(
    'Canvas exposes seat Semantics nodes and 2.0x accessibility font scale never overflows',
    (t) async {
      void collectLabels(SemanticsNode node, List<String> out) {
        final label = node.getSemanticsData().label;
        if (label.isNotEmpty) out.add(label);
        node.visitChildren((child) {
          collectLabels(child, out);
          return true;
        });
      }

      final handle = t.ensureSemantics();
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);

      for (final size in [const Size(390, 844), const Size(844, 390)]) {
        await t.binding.setSurfaceSize(size);
        await t.pumpWidget(const ConcertApp());
        await t.pumpAndSettle();
        // Also open expanded ticket sheet and legend at 2.0x font scale.
        canvas(t).mapController.toggleSeat('ST-L01');
        await t.tap(key('show-legend'));
        await t.tap(key('toggle-ticket-sheet'));
        await t.pumpAndSettle();

        final labels = <String>[];
        collectLabels(
          t.binding.pipelineOwner.semanticsOwner!.rootSemanticsNode!,
          labels,
        );
        expect(
          labels.any((l) => l.contains('Ghế ST-L01, khu Standing')),
          isTrue,
        );
        expect(t.takeException(), isNull);
        await t.tap(key('show-legend'));
        await t.pumpAndSettle();
      }
      handle.dispose();

      final cache = SeatMapPaintCache();
      addTearDown(cache.dispose);
      expect(cache.rowLabels.length, 32);
      // Stadium bowl arc: outer wing columns sit closer to stage than center.
      expect(
        ConcertMockData.stadiumArcOffset(150),
        lessThan(ConcertMockData.stadiumArcOffset(800)),
      );
      await close(t);
    },
  );
}
