import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart'; // để debug log
import 'screens/home_screen.dart'; // Giả sử HomeScreen nằm trong thư mục screens
import 'db/db_helper.dart'; // Chứa hàm debugPrintAllImages

Future<void> main() async {
  // ✅ Khởi tạo binding Flutter (bắt buộc khi async trong main)
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Cố định chỉ cho phép dùng màn hình dọc
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // ✅ Chuẩn bị database
  try {
    await DBHelper.prepareDatabaseFromAssets();
    if (kDebugMode) {
      debugPrint("✅ Database đã copy thành công từ assets/in_old_days.db!");
    }

    // 🔎 DÒNG DEBUG QUAN TRỌNG ĐÃ THÊM: In ra 20 đường dẫn ảnh đầu tiên trong DB
    await DBHelper.debugPrintAllImages();

  } catch (e, st) {
    if (kDebugMode) {
      debugPrint("❌ Lỗi khi chuẩn bị DB: $e");
      debugPrintStack(stackTrace: st);
    }
  }

  // ✅ Chạy ứng dụng
  runApp(const InOldDaysApp());
}

class InOldDaysApp extends StatelessWidget {
  const InOldDaysApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'In Old Days',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true, // 🌟 Material Design 3
      ),
      home: const HomeScreen(), // 👈 Màn hình chính
      builder: (context, child) {
        // ✅ Bọc để tránh layout bị lỗi khi bàn phím hiện
        return GestureDetector(
          onTap: () => FocusScope.of(context).unfocus(),
          child: child,
        );
      },
    );
  }
}