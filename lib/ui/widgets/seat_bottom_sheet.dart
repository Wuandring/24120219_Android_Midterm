import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/seat.dart';
import '../../state/concert_map_controller.dart';
import '../../state/seat_map_render_state.dart';

class SeatBottomSheet extends StatelessWidget {
  const SeatBottomSheet({
    super.key,
    required this.mapController,
    required this.sheetController,
    required this.minSize,
    required this.maxSize,
    required this.onFocus,
    this.onBookingConfirmed,
    this.compact = false,
  });
  final ConcertMapController mapController;
  final DraggableScrollableController sheetController;
  final double minSize, maxSize;
  final bool compact;
  final ValueChanged<Seat> onFocus;
  final ValueChanged<(int count, String formattedTotal)>? onBookingConfirmed;

  @override
  Widget build(BuildContext context) => DraggableScrollableSheet(
    expand: false,
    controller: sheetController,
    minChildSize: minSize,
    initialChildSize: minSize,
    maxChildSize: maxSize,
    snap: true,
    snapSizes: [minSize, maxSize],
    builder: (context, scrollController) => Material(
      color: const Color(0xFF141417),
      elevation: 0,

      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(22)),
        side: BorderSide(color: Color(0x73C9A96E), width: 0.8),
      ),
      clipBehavior: Clip.antiAlias,
      child: ValueListenableBuilder<SeatMapRenderState>(
        valueListenable: mapController,
        builder: (context, state, _) {
          final seats = mapController.selectedSeats;
          final inspected = mapController.inspectedSeat;
          final inspectedEffective = inspected != null
              ? mapController.effectiveStatus(inspected)
              : null;
          final summary = seats.isNotEmpty
              ? '${mapController.selectedCount} ghế • ${mapController.formattedTotalPrice}'
              : inspected != null
              ? '${inspected.id} • ${inspectedEffective == SeatStatus.booked ? 'Đã đặt' : 'Đang khóa'}'
              : 'Chạm ghế trống để chọn vé';
          return Column(
            children: [
              MediaQuery.withClampedTextScaling(
                maxScaleFactor: 1.2,
                child: GestureDetector(
                  key: const ValueKey('ticket-drag-handle'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragUpdate: (details) {
                    final current = sheetController.size;
                    final delta = sheetController.pixelsToSize(
                      details.delta.dy,
                    );
                    sheetController.jumpTo(
                      (current - delta).clamp(minSize, maxSize),
                    );
                  },
                  onVerticalDragEnd: (_) {
                    final target = sheetController.size < (minSize + maxSize) / 2
                        ? minSize
                        : maxSize;
                    sheetController.animateTo(
                      target,
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                    );
                  },
                  child: SizedBox(
                    height: compact ? 50 : 58,
                    child: Column(
                      children: [
                        Container(
                          width: 36,
                          height: 4,
                          margin: const EdgeInsets.only(top: 4, bottom: 2),
                          decoration: BoxDecoration(
                            color: const Color(0xFFC9A96E),
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                        SizedBox(
                          height: compact ? 38 : 46,
                          child: Row(
                            children: [
                              const SizedBox(width: 12),
                              const Icon(
                                Icons.confirmation_number_outlined,
                                color: Color(0xFFE5C67E),
                                size: 22,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  summary,
                                  key: const ValueKey('ticket-summary'),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                    color: Color(0xFFF5F2EB),
                                  ),
                                ),
                              ),
                              AnimatedBuilder(
                                animation: sheetController,
                                builder: (context, _) {
                                  final expanded =
                                      sheetController.isAttached &&
                                      sheetController.size > minSize + 0.015;
                                  return expanded && seats.length >= 2
                                      ? TextButton(
                                          key: const ValueKey(
                                            'clear-ticket-selection',
                                          ),
                                          style: TextButton.styleFrom(
                                            foregroundColor: const Color(
                                              0xFFE5C67E,
                                            ),
                                            padding: const EdgeInsets.symmetric(
                                              horizontal: 6,
                                            ),
                                            minimumSize: const Size(0, 32),
                                            textStyle: const TextStyle(
                                              fontSize: 11,
                                              fontFamily: 'Roboto',
                                            ),
                                          ),
                                          onPressed: () {
                                            HapticFeedback.selectionClick();
                                            mapController.clearSelection();
                                          },
                                          child: const Text('Xóa tất cả'),
                                        )
                                      : const SizedBox.shrink();
                                },
                              ),
                              AnimatedBuilder(
                                animation: sheetController,
                                builder: (context, _) {
                                  final expanded =
                                      sheetController.isAttached &&
                                      sheetController.size >
                                          (minSize + maxSize) / 2;
                                  return IconButton(
                                    key: const ValueKey('toggle-ticket-sheet'),
                                    tooltip: expanded
                                        ? 'Thu gọn vé'
                                        : 'Mở danh sách vé',
                                    onPressed: () => sheetController.animateTo(
                                      expanded ? minSize : maxSize,
                                      duration: const Duration(
                                        milliseconds: 250,
                                      ),
                                      curve: Curves.easeOutCubic,
                                    ),
                                    icon: Icon(
                                      expanded
                                          ? Icons.keyboard_arrow_down
                                          : Icons.keyboard_arrow_up,
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              Expanded(
                child: AnimatedBuilder(
                  animation: sheetController,
                  builder: (context, child) {
                    final collapsed =
                        !sheetController.isAttached ||
                        sheetController.size <= minSize + 0.015;
                    return IgnorePointer(
                      ignoring: collapsed,
                      child: Opacity(
                        key: const ValueKey('ticket-list-visibility'),
                        opacity: collapsed ? 0 : 1,
                        child: child,
                      ),
                    );
                  },
                  child: Column(
                    children: [
                      Expanded(
                        child: ListView.builder(
                          key: const ValueKey('selected-seats-list'),
                          controller: scrollController,
                          padding: const EdgeInsets.only(bottom: 8),
                          itemCount:
                              (inspected != null ? 1 : 0) +
                              (seats.isEmpty ? 1 : seats.length),
                          itemBuilder: (context, index) {
                            if (inspected != null && index == 0) {
                              final inspectedZone = switch (inspected.zone) {
                                SeatZone.standing => 'Standing',
                                SeatZone.vip => 'VIP',
                                SeatZone.standard => 'Standard',
                              };
                              final inspectedStatus =
                                  inspectedEffective == SeatStatus.booked
                                  ? 'Đã đặt'
                                  : 'Đang khóa';
                              return Container(
                                key: const ValueKey('inspected-seat-banner'),
                                margin: const EdgeInsets.fromLTRB(
                                  12,
                                  6,
                                  12,
                                  4,
                                ),
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 12,
                                  vertical: 8,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFF1B1B20),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFF3A3326),
                                    width: 0.7,
                                  ),
                                ),
                                child: Text(
                                  'Thông tin ghế ${inspected.id}: Khu $inspectedZone • $inspectedStatus • ${ConcertMapController.formatVnd(inspected.price)}',
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    color: Color(0xFFD6D1C4),
                                  ),
                                ),
                              );
                            }
                            final seatIndex =
                                index - (inspected != null ? 1 : 0);
                            if (seats.isEmpty)
                              return const Padding(
                                padding: EdgeInsets.all(16),
                                child: Text(
                                  'Chưa chọn ghế. Chọn trên sơ đồ để thêm vào vé.',
                                  style: TextStyle(color: Color(0xFFB8B3A6)),
                                ),
                              );
                            final seat = seats[seatIndex];
                            final color = switch (seat.zone) {
                              SeatZone.standing => const Color(0xFF7E7CE0),
                              SeatZone.vip => const Color(0xFFDF7A33),
                              SeatZone.standard => const Color(0xFF3FA8A8),
                            };
                            final zoneName = switch (seat.zone) {
                              SeatZone.standing => 'Standing',
                              SeatZone.vip => 'VIP',
                              SeatZone.standard => 'Standard',
                            };
                            return ListTile(
                              dense: compact,
                              key: ValueKey('seat-row-${seat.id}'),
                              selected: state.focusedSeatId == seat.id,
                              leading: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: color,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              title: Text(
                                '${seat.id} • $zoneName',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              subtitle: Text(
                                ConcertMapController.formatVnd(seat.price),
                              ),
                              onTap: () => onFocus(seat),
                              trailing: IconButton(
                                key: ValueKey('delete-${seat.id}'),
                                tooltip: 'Bỏ ghế ${seat.id}',
                                icon: const Icon(Icons.close),
                                onPressed: () {
                                  HapticFeedback.selectionClick();
                                  mapController.removeSeat(seat.id);
                                },
                              ),
                            );
                          },
                        ),
                      ),
                      if (seats.isNotEmpty)
                        MediaQuery.withClampedTextScaling(
                          maxScaleFactor: 1.2,
                          child: Padding(
                            padding: EdgeInsets.fromLTRB(
                              12,
                              2,
                              12,
                              compact ? 6 : 8,
                            ),
                            child: SizedBox(
                              width: double.infinity,
                              height: compact ? 34 : 38,
                              child: FilledButton.icon(
                                key: const ValueKey('confirm-mock-booking'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: const Color(0xFFE5C67E),
                                  foregroundColor: const Color(0xFF141417),
                                  textStyle: const TextStyle(
                                    fontFamily: 'Roboto',
                                    fontWeight: FontWeight.w700,
                                    fontSize: 12.5,
                                  ),
                                ),
                                icon: const Icon(Icons.check_circle_outline, size: 17),
                                label: Text(
                                  'Đặt vé mẫu (${mapController.selectedCount})',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                onPressed: () {
                                  HapticFeedback.mediumImpact();
                                  final result = mapController.confirmBooking();
                                  if (result != null) {
                                    onBookingConfirmed?.call(result);
                                  }
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}
