import 'package:flutter/material.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as maplibre;

import '../db/db_helper.dart';
import '../models/event.dart';

class EventMapScreen extends StatefulWidget {
  final int year;
  final int? month;
  final int? day;
  final List<EventModel>? events; // ✅ thêm để nhận sự kiện truyền vào (nếu có)

  const EventMapScreen({
    super.key,
    required this.year,
    this.month,
    this.day,
    this.events,
  });

  @override
  State<EventMapScreen> createState() => _EventMapScreenState();
}

class _EventMapScreenState extends State<EventMapScreen> {
  List<EventModel> _events = [];
  bool _loading = true;
  maplibre.MaplibreMapController? _controller;

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  /// ✅ Load sự kiện từ DB (hoặc nhận từ tham số truyền vào)
  Future<void> _loadEvents() async {
    if (widget.events != null) {
      _events = widget.events!
          .where((e) => e.latitude != null && e.longitude != null)
          .toList();
      setState(() => _loading = false);
      return;
    }

    List<Map<String, dynamic>> rawData;
    if (widget.month == null) {
      rawData = await DBHelper.eventsOfYear(widget.year);
    } else {
      rawData = await DBHelper.eventsOfMonth(widget.year, widget.month!);
    }

    List<EventModel> events = rawData.map((e) => EventModel.fromMap(e)).toList();

    // ✅ Lọc theo ngày nếu có
    if (widget.day != null) {
      events = events.where((e) {
        if (e.date == null) return false;
        return e.date!.year == widget.year &&
            e.date!.month == widget.month &&
            e.date!.day == widget.day;
      }).toList();
    }

    setState(() {
      _events = events.where((e) => e.latitude != null && e.longitude != null).toList();
      _loading = false;
    });
  }

  /// ✅ Khi bản đồ đã sẵn sàng
  Future<void> _onMapCreated(maplibre.MaplibreMapController controller) async {
    _controller = controller;

    // ✅ Thêm marker cho từng sự kiện
    for (final e in _events) {
      await _controller!.addSymbol(
        maplibre.SymbolOptions(
          geometry: maplibre.LatLng(e.latitude!, e.longitude!),
          textField: e.title,
          textSize: 12.0,
          textOffset: const Offset(0, 1.2), // ✅ dùng Offset đúng kiểu
          iconImage: "marker-15",
          iconSize: 1.2,
        ),
      );
    }

    // ✅ Zoom tới sự kiện đầu tiên nếu có
    if (_events.isNotEmpty) {
      final first = _events.first;
      await _controller!.animateCamera(
        maplibre.CameraUpdate.newLatLngZoom(
          maplibre.LatLng(first.latitude!, first.longitude!),
          5.5,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final title = StringBuffer('🗺️ Bản đồ sự kiện — ${widget.year}');
    if (widget.month != null) title.write(' / Tháng ${widget.month}');
    if (widget.day != null) title.write(' / Ngày ${widget.day}');

    return Scaffold(
      appBar: AppBar(title: Text(title.toString())),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : Stack(
        children: [
          maplibre.MaplibreMap(
            styleString: 'https://demotiles.maplibre.org/style.json',
            initialCameraPosition: const maplibre.CameraPosition(
              target: maplibre.LatLng(16.0, 106.0),
              zoom: 5.0,
            ),
            onMapCreated: _onMapCreated,
            myLocationEnabled: false,
            compassEnabled: true,
          ),

          // 🧭 Tổng số sự kiện có vị trí
          Positioned(
            top: 12,
            left: 12,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.6),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '📍 ${_events.length} sự kiện có vị trí',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
