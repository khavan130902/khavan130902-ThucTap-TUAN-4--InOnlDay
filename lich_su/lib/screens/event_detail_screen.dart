import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/db_helper.dart';
import '../models/event.dart';
import 'package:maplibre_gl/maplibre_gl.dart' as maplibre;
import 'package:flutter/services.dart'; // Cần thiết cho DefaultAssetBundle

class EventDetailScreen extends StatefulWidget {
  final int eventId;
  const EventDetailScreen({super.key, required this.eventId});

  @override
  State<EventDetailScreen> createState() => _EventDetailScreenState();
}

class _EventDetailScreenState extends State<EventDetailScreen> {
  EventModel? _event;
  bool _loading = true;
  maplibre.MaplibreMapController? _mapController;

  @override
  void initState() {
    super.initState();
    _loadEvent();
  }

  /// 📦 Lấy dữ liệu sự kiện từ DB
  Future<void> _loadEvent() async {
    final e = await DBHelper.getEventById(widget.eventId);
    setState(() {
      _event = e != null ? EventModel.fromMap(e) : null;
      _loading = false;
    });
  }

  /// 🖼️ Xử lý hiển thị ảnh (Asset hoặc Network)
  Widget _buildImageWidget(String? imageUrl) {
    if (imageUrl == null || imageUrl.trim().isEmpty) {
      return const Center(
        child: Icon(Icons.image_not_supported, size: 80, color: Colors.grey),
      );
    }

    String path = imageUrl.replaceAll("\\", "/");
    final bool isNetwork =
        path.startsWith('http://') || path.startsWith('https://');

    if (isNetwork) {
      // Ảnh từ mạng
      return Image.network(
        path,
        height: 220,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (context, error, stackTrace) => const Center(
          child: Text('⚠️ Lỗi tải ảnh mạng',
              style: TextStyle(color: Colors.red)),
        ),
      );
    } else {
      // Ảnh asset cục bộ
      String assetPath = path;

      // 🌟 FIX CUỐI CÙNG: Thay thế dấu gạch ngang (-) bằng dấu gạch dưới (_)
      // để khớp với tên file Asset (ví dụ: 1-4-1975.png thành 1_4_1975.png)
      assetPath = assetPath.replaceAll('-', '_'); // <--- DÒNG ĐÃ THÊM

      // Nếu DB chỉ lưu tên file thì thêm prefix
      if (!assetPath.startsWith('assets/')) {
        assetPath = 'assets/Image/$assetPath';
      }

      // Thử các trường hợp đuôi ảnh khác nhau
      List<String> candidates = [];
      if (assetPath.endsWith(".png") || assetPath.endsWith(".jpg")) {
        candidates.add(assetPath);
      } else {
        candidates.add("${assetPath}.png");
        candidates.add("${assetPath}.jpg");
      }

      return FutureBuilder<String?>(
        future: _tryLoadAsset(candidates),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasData && snapshot.data != null) {
            return Image.asset(
              snapshot.data!,
              height: 220,
              width: double.infinity,
              fit: BoxFit.cover,
            );
          }
          return const Center(
            child: Icon(Icons.broken_image, size: 80, color: Colors.grey),
          );
        },
      );
    }
  }

  /// 🔍 Thử tìm asset nào tồn tại trong danh sách
  Future<String?> _tryLoadAsset(List<String> candidates) async {
    for (var path in candidates) {
      try {
        await DefaultAssetBundle.of(context).load(path);
        debugPrint("✅ Tìm thấy asset: $path");
        return path;
      } catch (e) {
        debugPrint("❌ Không tìm thấy: $path");
      }
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final String? imageUrl = _event?.imageUrl;
    final String eventDescription = _event?.description ?? '';
    final String eventSource = _event?.source ?? '';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Chi tiết sự kiện'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.of(context).pop();
          },
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : (_event == null)
          ? const Center(
        child: Text(
          '❌ Sự kiện không tồn tại hoặc đã bị xóa.',
          style: TextStyle(fontSize: 16),
        ),
      )
          : SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🏷️ Tiêu đề
            Text(
              _event!.title,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),

            // 📅 Ngày tháng
            Text(
              _event!.date != null
                  ? '📆 Ngày: ${DateFormat('dd/MM/yyyy').format(_event!.date!)}'
                  : (_event!.year != null
                  ? '📆 Năm: ${_event!.year}'
                  : '📆 Ngày: Không rõ'),
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 12),

            // 🖼️ Hình ảnh
            ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: SizedBox(
                height: 220,
                width: double.infinity,
                child: _buildImageWidget(imageUrl),
              ),
            ),
            const SizedBox(height: 16),

            // 📜 Nội dung sự kiện
            if (eventDescription.isNotEmpty) ...[
              Text(
                eventDescription,
                style: const TextStyle(fontSize: 16, height: 1.4),
              ),
              const SizedBox(height: 16),
            ],

            // 📚 Nguồn
            if (eventSource.isNotEmpty) ...[
              Text(
                '📚 Nguồn: $eventSource',
                style: const TextStyle(
                  fontStyle: FontStyle.italic,
                  color: Colors.grey,
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 🗺️ Bản đồ (nếu có toạ độ)
            if (_event!.latitude != null &&
                _event!.longitude != null) ...[
              const Text(
                "🗺️ Vị trí sự kiện:",
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 300,
                child: maplibre.MaplibreMap(
                  styleString:
                  'https://demotiles.maplibre.org/style.json',
                  initialCameraPosition: maplibre.CameraPosition(
                    target: maplibre.LatLng(
                      _event!.latitude!,
                      _event!.longitude!,
                    ),
                    zoom: 6.0,
                  ),
                  onMapCreated: (controller) async {
                    _mapController = controller;
                    await _mapController!.addSymbol(
                      maplibre.SymbolOptions(
                        geometry: maplibre.LatLng(
                          _event!.latitude!,
                          _event!.longitude!,
                        ),
                        textField: _event!.title ?? 'Sự kiện',
                        iconSize: 1.2,
                        textOffset: const Offset(0, 1.0),
                        iconImage: "marker-15",
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
            ],

            // 📍 Địa điểm
            if (_event!.locationName?.isNotEmpty ?? false)
              Text(
                '📍 Địa điểm: ${_event!.locationName ?? ''}',
                style: const TextStyle(fontSize: 16),
              ),
            if (_event!.region?.isNotEmpty ?? false)
              Text(
                '🌍 Khu vực: ${_event!.region ?? ''}',
                style: const TextStyle(fontSize: 16),
              ),
          ],
        ),
      ),
    );
  }
}