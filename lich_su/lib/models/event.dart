import 'package:flutter/foundation.dart';

class EventModel {
  final int eventId;

  // 🏷️ title và description luôn required (không null)
  final String title;
  final String description;

  // Các trường khác là optional
  final DateTime? date;
  final int? year;
  final int? locationId;
  final String? imageUrl;
  final String? source;
  final double? latitude;
  final double? longitude;
  final String? locationName;
  final String? region;

  EventModel({
    required this.eventId,
    required this.title,
    required this.description,
    this.date,
    this.year,
    this.locationId,
    this.imageUrl,
    this.source,
    this.latitude,
    this.longitude,
    this.locationName,
    this.region,
  });

  /// ✅ Parse từ Map (row SQLite) -> EventModel
  factory EventModel.fromMap(Map<String, dynamic> m) {
    // === Xử lý Event ID (bắt buộc) ===
    int eventIdValue = m['event_id'] is int
        ? m['event_id'] as int
        : int.tryParse(m['event_id']?.toString() ?? '0') ?? 0;

    // === Title & Description (bắt buộc) ===
    String titleValue = m['title']?.toString().trim() ?? '';
    String descriptionValue = m['description']?.toString().trim() ?? '';

    // 📆 Xử lý ngày tháng
    DateTime? dt;
    if (m['date'] != null) {
      final rawDate = m['date'].toString().replaceAll('/', '-').trim();
      try {
        dt = DateTime.tryParse(rawDate);
      } catch (e) {
        if (kDebugMode) {
          debugPrint("⚠️ Lỗi parse ngày từ DB: $rawDate → $e");
        }
        dt = null;
      }
    }

    // 📍 Xử lý tọa độ
    double? lat;
    double? lon;
    if (m['latitude'] != null) {
      lat = m['latitude'] is num
          ? (m['latitude'] as num).toDouble()
          : double.tryParse(m['latitude'].toString());
    }
    if (m['longitude'] != null) {
      lon = m['longitude'] is num
          ? (m['longitude'] as num).toDouble()
          : double.tryParse(m['longitude'].toString());
    }

    // ⚙️ Xử lý số nguyên
    int? yearValue = m['year'] != null
        ? (m['year'] is int
        ? m['year'] as int
        : int.tryParse(m['year'].toString()))
        : null;

    int? locationIdValue = m['location_id'] != null
        ? (m['location_id'] is int
        ? m['location_id'] as int
        : int.tryParse(m['location_id'].toString()))
        : null;

    // 🖼️ Xử lý image_url: trim + chuẩn hóa path
    String? imagePath = m['image_url']?.toString().trim();
    if (imagePath != null && imagePath.isNotEmpty) {
      imagePath = imagePath.replaceAll("\\", "/");
    }

    // === Trả về model ===
    return EventModel(
      eventId: eventIdValue,
      title: titleValue,
      description: descriptionValue,
      date: dt,
      year: yearValue,
      locationId: locationIdValue,
      imageUrl: imagePath,
      source: m['source']?.toString(),
      latitude: lat,
      longitude: lon,
      locationName: m['location_name']?.toString(),
      region: m['region']?.toString(),
    );
  }

  /// ✅ Convert model -> Map (để insert/update DB)
  Map<String, dynamic> toMap() {
    return {
      'event_id': eventId,
      'title': title,
      'description': description,
      'date': date?.toIso8601String(),
      'year': year,
      'location_id': locationId,
      'image_url': imageUrl,
      'source': source,
      'latitude': latitude,
      'longitude': longitude,
      'location_name': locationName,
      'region': region,
    };
  }
}
