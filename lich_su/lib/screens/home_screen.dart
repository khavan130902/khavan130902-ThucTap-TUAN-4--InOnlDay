import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../db/db_helper.dart';
import '../models/event.dart';
import 'event_list_screen.dart';
import 'event_map_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _year = DateTime.now().year;
  int? _month;
  bool _loading = true;
  List<EventModel> _events = [];

  @override
  void initState() {
    super.initState();
    _loadEvents();
  }

  /// ✅ Load danh sách sự kiện từ DB (lọc theo năm & tháng nếu có)
  Future<void> _loadEvents() async {
    setState(() => _loading = true);

    List<Map<String, dynamic>> rawData;
    if (_month != null) {
      rawData = await DBHelper.eventsOfMonth(_year, _month!);
    } else {
      rawData = await DBHelper.eventsOfYear(_year);
    }

    setState(() {
      _events = rawData.map((e) => EventModel.fromMap(e)).toList();
      _loading = false;
    });
  }

  /// 🆕 Chọn Ngày/Tháng/Năm (thay thế chức năng chọn Năm cũ)
  void _openFullDatePicker() async {
    final DateTime? pickedDate = await showDatePicker(
      context: context,
      initialDate: DateTime(_year, _month ?? 1),
      firstDate: DateTime(1000),
      lastDate: DateTime(DateTime.now().year + 50),
      helpText: 'Chọn Năm (và tháng/ngày nếu muốn)',
      cancelText: 'Hủy',
      confirmText: 'Chọn',
      // Có thể thêm locale: const Locale('vi', 'VN'), nếu bạn đã cấu hình Localization
    );

    // Khi người dùng chọn một ngày, chúng ta chỉ cần cập nhật _year và giữ nguyên _month nếu chưa đổi
    if (pickedDate != null && pickedDate.year != _year) {
      setState(() {
        _year = pickedDate.year;
        // Giữ nguyên _month, chỉ reset nếu người dùng muốn chọn lại cả tháng
        // _month = null; // Tùy chọn: reset tháng nếu đổi năm
      });
      await _loadEvents();
    }
  }

  /// ✅ Chọn tháng (hoặc "Cả năm") - GIỮ NGUYÊN
  void _openMonthPicker() async {
    final picked = await showDialog<int?>(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          title: const Text('Chọn tháng'),
          content: ListView.builder(
            shrinkWrap: true,
            itemCount: 13,
            itemBuilder: (context, index) {
              if (index == 0) {
                return ListTile(
                  title: const Text("📅 Cả năm"),
                  onTap: () => Navigator.pop(ctx, null),
                );
              }
              return ListTile(
                title: Text("Tháng $index"),
                onTap: () => Navigator.pop(ctx, index),
              );
            },
          ),
        );
      },
    );

    if (picked != _month) {
      setState(() => _month = picked);
      await _loadEvents();
    }
  }

  /// ✅ Mở danh sách sự kiện đầy đủ
  void _openListView() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventListScreen(events: _events),
      ),
    );
  }

  /// ✅ Mở bản đồ sự kiện
  void _openMapView() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => EventMapScreen(
          year: _year,
          month: _month,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("📜 In Old Days "),
        actions: [
          IconButton(
            icon: const Icon(Icons.calendar_month),
            tooltip: "Chọn năm (hoặc ngày/tháng/năm)", // Đã đổi tooltip
            onPressed: _openFullDatePicker, // Đã đổi sang hàm mới
          ),
          IconButton(
            icon: const Icon(Icons.filter_alt_outlined),
            tooltip: "Chọn tháng",
            onPressed: _openMonthPicker, // Giữ nguyên
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _events.isEmpty
          ? const Center(
        child: Text(
          "😢 Không có sự kiện nào trong thời gian này.",
          style: TextStyle(fontSize: 16),
        ),
      )
          : Column(
        children: [
          // Header thống kê
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(
              "📅 Năm $_year${_month != null ? " - Tháng $_month" : ""}\n"
                  "📌 Tổng sự kiện: ${_events.length}",
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          // Danh sách sự kiện
          Expanded(
            child: ListView.builder(
              itemCount: _events.length,
              itemBuilder: (ctx, i) {
                final e = _events[i];
                final dateStr = e.date != null
                    ? DateFormat('dd/MM/yyyy').format(e.date!)
                    : "Ngày không rõ";

                return Card(
                  margin: const EdgeInsets.symmetric(
                      horizontal: 12, vertical: 6),
                  child: ListTile(
                    leading: e.imageUrl != null &&
                        e.imageUrl!.isNotEmpty
                        ? ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Image.network(
                        e.imageUrl!,
                        width: 60,
                        height: 60,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) =>
                        const Icon(Icons
                            .image_not_supported),
                      ),
                    )
                        : const Icon(Icons.event,
                        size: 40, color: Colors.blueGrey),
                    title: Text(e.title),
                    subtitle: Text(
                      "$dateStr • ${e.locationName ?? 'Không rõ địa điểm'}",
                    ),
                    // 👉 Mở chi tiết từng sự kiện (sau này có EventDetailScreen)
                    onTap: () {
                      // Hiện tạm chi tiết bằng SnackBar
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text("Mở sự kiện: ${e.title}"),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.list), label: "Danh sách"),
          BottomNavigationBarItem(icon: Icon(Icons.map), label: "Bản đồ"),
        ],
        onTap: (index) {
          if (index == 0) {
            _openListView();
          } else {
            _openMapView();
          }
        },
      ),
    );
  }
}