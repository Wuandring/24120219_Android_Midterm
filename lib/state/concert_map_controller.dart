import 'dart:collection';

import 'package:flutter/foundation.dart';

import '../data/concert_mock_data.dart';
import '../data/seat.dart';
import 'seat_map_render_state.dart';
import 'filter_state.dart';

class ConcertMapController extends ValueNotifier<SeatMapRenderState> {
  ConcertMapController() : super(SeatMapRenderState());
  final LinkedHashSet<String> _selectedSeatIds = LinkedHashSet<String>();
  final Set<String> _sessionBookedIds = <String>{};
  final Map<String, Seat> _seats = {
    for (final seat in ConcertMockData.seats) seat.id: seat,
  };
  String? _focusedSeatId;
  Seat? _inspectedSeat;
  FilterState _filters = const FilterState();
  FilterState get filters => _filters;
  bool get hasActiveFilters => _filters.isActive;
  int get matchedCount => value.matchingSeatIds?.length ?? _seats.length;
  String get activeFilterDescription => _filters.description;
  Set<String> get sessionBookedSeatIds => UnmodifiableSetView(_sessionBookedIds);
  SeatStatus effectiveStatus(Seat seat) =>
      _sessionBookedIds.contains(seat.id) ? SeatStatus.booked : seat.status;
  bool canTapSeat(Seat seat) =>
      _selectedSeatIds.contains(seat.id) ||
      (value.matchingSeatIds?.contains(seat.id) ?? true);

  void setZoneFilter(SeatZone? zone) {
    _filters = FilterState(
      zone: zone,
      status: _filters.status,
      query: _filters.query,
    );
    _publish();
  }

  void setStatusFilter(SeatFilterStatus status) {
    _filters = FilterState(
      zone: _filters.zone,
      status: status,
      query: _filters.query,
    );
    _publish();
  }

  void setSearchQuery(String query) {
    _filters = FilterState(
      zone: _filters.zone,
      status: _filters.status,
      query: query,
    );
    _publish();
  }

  void clearFilters() {
    _filters = const FilterState();
    _publish();
  }

  Set<String> get selectedSeatIds => UnmodifiableSetView(_selectedSeatIds);
  List<Seat> get selectedSeats =>
      List.unmodifiable(_selectedSeatIds.map((id) => _seats[id]!));
  int get selectedCount => _selectedSeatIds.length;
  int get totalPrice =>
      _selectedSeatIds.fold(0, (sum, id) => sum + _seats[id]!.price);
  String get formattedTotalPrice => formatVnd(totalPrice);
  String? get focusedSeatId => _focusedSeatId;
  Seat? get inspectedSeat => _inspectedSeat;
  Seat? get focusedSeat => _seats[_focusedSeatId];

  static String formatVnd(int amount) =>
      '${amount.toString().replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+(?!\d))'), (m) => '${m[1]}.')} đ';

  void _publish() => value = SeatMapRenderState(
    selectedSeatIds: _selectedSeatIds,
    bookedSeatIds: _sessionBookedIds,
    matchingSeatIds: hasActiveFilters
        ? {
            for (final seat in _seats.values)
              if (_filters.matches(seat, _selectedSeatIds, _sessionBookedIds))
                seat.id,
          }
        : null,
    focusedSeatId: _focusedSeatId,
  );

  bool toggleSeat(String id) {
    final seat = _seats[id];
    if (seat == null || effectiveStatus(seat) != SeatStatus.available)
      return false;
    if (!canTapSeat(seat)) return false;
    _inspectedSeat = null;
    if (_selectedSeatIds.contains(id)) {
      removeSeat(id);
    } else {
      _selectedSeatIds.add(id);
      _publish();
    }
    return true;
  }

  /// Confirms a mock booking in memory, transitioning selected seats to booked.
  (int count, String formattedTotal)? confirmBooking() {
    if (_selectedSeatIds.isEmpty) return null;
    final count = selectedCount;
    final formatted = formattedTotalPrice;
    _sessionBookedIds.addAll(_selectedSeatIds);
    _selectedSeatIds.clear();
    _focusedSeatId = null;
    _inspectedSeat = null;
    _publish();
    return (count, formatted);
  }

  Map<String, Object?> toRestorableMap() => <String, Object?>{
    'selected': _selectedSeatIds.toList(),
    'booked': _sessionBookedIds.toList(),
    'focused': _focusedSeatId,
    'inspected': _inspectedSeat?.id,
    'zone': _filters.zone?.index,
    'status': _filters.status.index,
    'query': _filters.query,
  };

  void restoreFromMap(Map<Object?, Object?> raw) {
    _selectedSeatIds.clear();
    _sessionBookedIds.clear();
    final bookedList = raw['booked'];
    if (bookedList is List<Object?>) {
      for (final item in bookedList) {
        if (item is String &&
            _seats[item]?.status == SeatStatus.available) {
          _sessionBookedIds.add(item);
        }
      }
    }
    final selectedList = raw['selected'];
    if (selectedList is List<Object?>) {
      for (final item in selectedList) {
        if (item is String) {
          final seat = _seats[item];
          if (seat != null && effectiveStatus(seat) == SeatStatus.available) {
            _selectedSeatIds.add(seat.id);
          }
        }
      }
    }
    final focused = raw['focused'];
    _focusedSeatId =
        focused is String && _selectedSeatIds.contains(focused) ? focused : null;
    final inspected = raw['inspected'];
    _inspectedSeat = inspected is String ? _seats[inspected] : null;
    final zoneIdx = raw['zone'];
    final statusIdx = raw['status'];
    final query = raw['query'];
    _filters = FilterState(
      zone: zoneIdx is int && zoneIdx >= 0 && zoneIdx < SeatZone.values.length
          ? SeatZone.values[zoneIdx]
          : null,
      status: statusIdx is int &&
              statusIdx >= 0 &&
              statusIdx < SeatFilterStatus.values.length
          ? SeatFilterStatus.values[statusIdx]
          : SeatFilterStatus.all,
      query: query is String ? query : '',
    );
    _publish();
  }

  void inspectSeat(String id) {
    final seat = _seats[id];
    if (seat == null) return;
    _inspectedSeat = seat;
    _publish();
  }

  void removeSeat(String id) {
    if (!_selectedSeatIds.remove(id)) return;
    if (_focusedSeatId == id) _focusedSeatId = null;
    if (_inspectedSeat?.id == id) _inspectedSeat = null;
    _publish();
  }

  void clearSelection() {
    if (_selectedSeatIds.isEmpty &&
        _focusedSeatId == null &&
        _inspectedSeat == null)
      return;
    _selectedSeatIds.clear();
    _focusedSeatId = null;
    _inspectedSeat = null;
    _publish();
  }

  bool focusSeat(String id) {
    if (!_selectedSeatIds.contains(id)) return false;
    _focusedSeatId = id;
    _inspectedSeat = null;
    _publish();
    return true;
  }
}
