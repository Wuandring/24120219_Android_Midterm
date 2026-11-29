import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';

import '../../data/seat.dart';
import '../../engine/camera_transform.dart';
import '../../state/seat_map_render_state.dart';
import 'seat_map_paint_cache.dart';
export '../../state/seat_map_render_state.dart';

enum SeatVisualState { available, selected, booked, locked }

class SeatMapPainter extends CustomPainter {
  SeatMapPainter({
    required this.cache,
    required this.camera,
    required this.mapState,
    required this.fitScale,
    this.spotlight = kAlwaysCompleteAnimation,
  }) : super(repaint: Listenable.merge([camera, mapState, spotlight]));
  final SeatMapPaintCache cache;
  final ValueListenable<CameraTransform> camera;
  final ValueListenable<SeatMapRenderState> mapState;
  final double fitScale;
  final Animation<double> spotlight;
  int lastPaintedSeatCount = 0, lastPaintedCodeCount = 0;
  bool get showSeatCodes => camera.value.scale >= 1.35 * fitScale;
  SeatVisualState visualState(Seat s) {
    if (s.status == SeatStatus.booked ||
        mapState.value.bookedSeatIds.contains(s.id)) {
      return SeatVisualState.booked;
    }
    if (s.status == SeatStatus.locked) return SeatVisualState.locked;
    return mapState.value.selectedSeatIds.contains(s.id)
        ? SeatVisualState.selected
        : SeatVisualState.available;
  }

  @override
  SemanticsBuilderCallback? get semanticsBuilder => _buildSemantics;

  List<CustomPainterSemantics> _buildSemantics(Size size) {
    if (size.isEmpty) return const [];
    final c = camera.value;
    final state = mapState.value;
    final left = -c.tx / c.scale, top = -c.ty / c.scale;
    final right = (size.width - c.tx) / c.scale,
        bottom = (size.height - c.ty) / c.scale;
    final nodes = <CustomPainterSemantics>[];
    for (var i = 0; i < cache.seats.length; i++) {
      final g = cache.seats[i];
      final b = g.rect;
      if (b.right <= left ||
          b.left >= right ||
          b.bottom <= top ||
          b.top >= bottom) {
        continue;
      }
      final visual = visualState(g.seat);
      final statusLabel = switch (visual) {
        SeatVisualState.available => 'Trống',
        SeatVisualState.selected => 'Đang chọn',
        SeatVisualState.booked => 'Đã đặt',
        SeatVisualState.locked => 'Đang khóa',
      };
      final zoneLabel = switch (g.seat.zone) {
        SeatZone.standing => 'Standing',
        SeatZone.vip => 'VIP',
        SeatZone.standard => 'Standard',
      };
      nodes.add(
        CustomPainterSemantics(
          key: ValueKey('sem-${g.seat.id}'),
          rect: Rect.fromLTWH(
            b.left * c.scale + c.tx,
            b.top * c.scale + c.ty,
            b.width * c.scale,
            b.height * c.scale,
          ),
          properties: SemanticsProperties(
            label: 'Ghế ${g.seat.id}, khu $zoneLabel, $statusLabel',
            textDirection: TextDirection.ltr,
            selected: visual == SeatVisualState.selected,
            button:
                visual == SeatVisualState.available ||
                visual == SeatVisualState.selected,
            enabled: state.matchingSeatIds?.contains(g.seat.id) ?? true,
          ),
        ),
      );
    }
    return nodes;
  }

  @override
  void paint(Canvas canvas, Size size) {
    lastPaintedSeatCount = 0;
    lastPaintedCodeCount = 0;
    if (size.isEmpty) return;
    canvas.drawPaint(cache.background);
    canvas.save();
    final c = camera.value;
    canvas.translate(c.tx, c.ty);
    canvas.scale(c.scale);
    canvas.drawPicture(cache.venuePicture);
    for (var i = 0; i < cache.labels.length; i++) {
      final l = cache.labels[i];
      if (!l.readableSection) continue;
      // Preserve anchored 2D geometry; only section headers get a legibility floor.
      canvas.save();
      canvas.translate(l.anchor.dx, l.anchor.dy);
      canvas.scale(math.max(1.0, 0.45 / c.scale));
      l.painter.paint(canvas, l.centeredPosition);
      canvas.restore();
    }
    // Scalar culling avoids creating inverse-transform Rect/point objects per frame.
    final left = -c.tx / c.scale, top = -c.ty / c.scale;
    final right = (size.width - c.tx) / c.scale,
        bottom = (size.height - c.ty) / c.scale;
    final state = mapState.value;
    final codes = showSeatCodes;
    for (var i = 0; i < cache.seats.length; i++) {
      final g = cache.seats[i];
      final b = g.cullBounds;
      if (b.right <= left ||
          b.left >= right ||
          b.bottom <= top ||
          b.top >= bottom)
        continue;
      lastPaintedSeatCount++;
      final visual = visualState(g.seat);
      final matches = state.matchingSeatIds?.contains(g.seat.id) ?? true;
      final ink = g.inks[visual.index + (matches ? 0 : 4)];
      if (g.seat.shape == SeatShape.circle) {
        canvas.drawCircle(g.center, g.radius, ink.fill);
        if (visual == SeatVisualState.selected ||
            visual == SeatVisualState.locked)
          canvas.drawCircle(g.center, g.radius, ink.border);
      } else {
        canvas.drawRRect(g.rounded, ink.fill);
        if (visual == SeatVisualState.selected ||
            visual == SeatVisualState.locked)
          canvas.drawRRect(g.rounded, ink.border);
      }
      if (g.seat.shape == SeatShape.roundedRectangle)
        canvas.drawRRect(g.backrest, ink.backrest);
      switch (visual) {
        case SeatVisualState.selected:
          canvas.drawPath(g.check, ink.symbol);
        case SeatVisualState.booked:
          canvas.drawPath(g.slash, ink.symbol);
        case SeatVisualState.locked:
          canvas.drawPath(g.cross, ink.symbol);
        case SeatVisualState.available:
          break;
      }
      if (!matches && visual == SeatVisualState.selected)
        canvas.drawPath(g.dashed, cache.dashedBorder);
      if (state.focusedSeatId == g.seat.id) {
        final radius =
            g.radius + 9 + 3 * math.sin(spotlight.value * math.pi * 6);
        canvas.drawCircle(g.center, radius, cache.spotlightGlow);
        canvas.drawCircle(g.center, radius, cache.spotlightRing);
      }
      if (codes && matches) {
        g.code.paint(canvas, g.codePosition);
        lastPaintedCodeCount++;
      }
    }
    if (state.focusedSeatId != null &&
        state.selectedSeatIds.contains(state.focusedSeatId) &&
        cache.focusedSeatId == state.focusedSeatId) {
      cache.sightlineInk.strokeWidth = 1.5 / c.scale;
      canvas.drawPath(cache.sightline, cache.sightlineInk);
      canvas.save();
      canvas.translate(
        cache.sightlineTagAnchor.dx,
        cache.sightlineTagAnchor.dy,
      );
      // Keep the distance tag readable in screen pixels at any map zoom.
      canvas.scale(1 / c.scale);
      canvas.translate(0, -38);
      canvas.drawRRect(cache.sightlineTag, cache.sightlineTagInk);
      canvas.drawRRect(cache.sightlineTag, cache.sightlineTagBorder);
      cache.sightlineText.paint(canvas, cache.sightlineTextPosition);
      canvas.restore();
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant SeatMapPainter oldDelegate) =>
      oldDelegate.cache != cache ||
      oldDelegate.camera != camera ||
      oldDelegate.mapState != mapState ||
      oldDelegate.fitScale != fitScale ||
      oldDelegate.spotlight != spotlight;
}
