import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:tilt/screens/login_screen.dart';
import '../services/firebase_service.dart';
import 'game_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final firebaseService = FirebaseService();

    return Scaffold(
      // 1. THÊM DRAWER (SIDEBAR) VÀO ĐÂY
      drawer: _buildSidebar(context, firebaseService),

      // 2. SỬ DỤNG APPBAR ĐỂ MỞ DRAWER
      appBar: AppBar(
        backgroundColor: const Color(0xFF0F2027),
        elevation: 0,
        // Tùy chỉnh màu sắc và độ đậm của chữ tiêu đề
        title: const Text(
          'RAGE GRID',
          style: TextStyle(
            color: Colors.amberAccent, // Đổi sang màu vàng sáng cho nổi bật
            fontSize: 22,
            fontWeight: FontWeight.w900, // Tăng độ dày chữ
            letterSpacing: 3, // Khoảng cách chữ rộng ra cho chất "game"
            shadows: [
              Shadow(
                color: Colors.black54,
                offset: Offset(2, 2),
                blurRadius: 4,
              ),
            ],
          ),
        ),
        centerTitle: true,
        // Tùy chỉnh màu sắc cho Icon menu (3 gạch)
        iconTheme: const IconThemeData(color: Colors.amberAccent, size: 28),
      ),

      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF0F2027), Color(0xFF203A43), Color(0xFF2C5364)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            const SizedBox(height: 20),
            const Text(
              'BẢNG VÀNG',
              style: TextStyle(
                color: Colors.amberAccent,
                fontSize: 28,
                fontWeight: FontWeight.w900,
                letterSpacing: 5,
              ),
            ),
            const SizedBox(height: 20),

            // PHẦN BẢNG XẾP HẠNG
            Expanded(
              child: Container(
                margin: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.white10),
                ),
                child: StreamBuilder<QuerySnapshot>(
                  stream: firebaseService.getLeaderboard(),
                  builder: (context, snapshot) {
                    if (snapshot.connectionState == ConnectionState.waiting) {
                      return const Center(
                        child: CircularProgressIndicator(
                          color: Colors.amberAccent,
                        ),
                      );
                    }
                    if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                      return const Center(
                        child: Text(
                          'Chưa có dữ liệu',
                          style: TextStyle(color: Colors.white54),
                        ),
                      );
                    }

                    final docs = snapshot.data!.docs;
                    return ListView.separated(
                      padding: const EdgeInsets.all(16),
                      itemCount: docs.length,
                      separatorBuilder: (context, index) =>
                          const SizedBox(height: 10),
                      itemBuilder: (context, index) {
                        var data = docs[index].data() as Map<String, dynamic>;
                        return _buildLeaderboardItem(index, data);
                      },
                    );
                  },
                ),
              ),
            ),

            // NÚT CHƠI NGAY CỐ ĐỊNH Ở DƯỚI
            _buildPlayButton(context),
          ],
        ),
      ),
    );
  }

  // --- WIDGET SIDEBAR (DRAWER) ---
  Widget _buildSidebar(BuildContext context, FirebaseService service) {
    return Drawer(
      backgroundColor: const Color(0xFF0F2027),
      child: Column(
        children: [
          // Header của Sidebar
          DrawerHeader(
            decoration: const BoxDecoration(color: Color(0xFF203A43)),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircleAvatar(
                    radius: 30,
                    backgroundColor: Colors.amberAccent,
                    child: Icon(Icons.person, size: 40, color: Colors.black),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    service.currentUser?.displayName ?? 'Người chơi',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Các Menu Item
          ListTile(
            leading: const Icon(Icons.home, color: Colors.amberAccent),
            title: const Text(
              'Trang chủ',
              style: TextStyle(color: Colors.white),
            ),
            onTap: () => Navigator.pop(context),
          ),
          ListTile(
            leading: const Icon(Icons.settings, color: Colors.white70),
            title: const Text('Cài đặt', style: TextStyle(color: Colors.white)),
            onTap: () {},
          ),

          const Spacer(), // Đẩy nút đăng xuất xuống cuối

          const Divider(color: Colors.white10),

          // NÚT ĐĂNG XUẤT TRONG SIDEBAR
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text(
              'Đăng xuất',
              style: TextStyle(
                color: Colors.redAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
            onTap: () => _showLogoutConfirm(context, service),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  // --- CÁC WIDGET PHỤ TRỢ ---
  Widget _buildLeaderboardItem(int index, Map<String, dynamic> data) {
    bool isTop1 = index == 0;
    bool isTop2 = index == 1;
    bool isTop3 = index == 2;
    bool isElite = index < 3;

    // Xác định màu sắc chủ đạo dựa trên hạng
    Color rankColor = isTop1
        ? Colors.amberAccent
        : (isTop2
              ? const Color(0xFFC0C0C0)
              : (isTop3 ? const Color(0xFFCD7F32) : Colors.white38));

    return Container(
      margin: const EdgeInsets.only(bottom: 4), // Tạo khoảng cách nhẹ
      decoration: BoxDecoration(
        // Hiệu ứng Glassmorphism: màu nền trong suốt nhẹ
        color: isElite
            ? rankColor.withOpacity(0.15)
            : Colors.white.withOpacity(0.05),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: isElite ? rankColor.withOpacity(0.5) : Colors.white10,
          width: isElite ? 1.5 : 1,
        ),
        // Đổ bóng cho Top 1 để tạo chiều sâu
        boxShadow: isTop1
            ? [
                BoxShadow(
                  color: Colors.amberAccent.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ]
            : [],
      ),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        // Cột Thứ hạng (Leading)
        leading: Container(
          width: 35,
          height: 35,
          alignment: Alignment.center,
          decoration: isElite
              ? BoxDecoration(
                  shape: BoxShape.circle,
                  color: rankColor.withOpacity(0.2),
                )
              : null,
          child: isElite
              ? Icon(Icons.emoji_events, color: rankColor, size: 20)
              : Text(
                  '${index + 1}',
                  style: const TextStyle(
                    color: Colors.white54,
                    fontWeight: FontWeight.bold,
                  ),
                ),
        ),
        // Tên người chơi
        title: Text(
          data['displayName'] ?? 'Ẩn danh',
          style: TextStyle(
            color: isElite ? Colors.white : Colors.white70,
            fontWeight: isElite ? FontWeight.w900 : FontWeight.bold,
            fontSize: isElite ? 18 : 16,
          ),
        ),
        // Chỉ số Level (Trailing)
        trailing: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            const Text(
              'LEVEL',
              style: TextStyle(
                color: Colors.white38,
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${data['highestLevel']}',
              style: TextStyle(
                color: isElite ? Colors.cyanAccent : Colors.white54,
                fontSize: 22,
                fontWeight: FontWeight.w900,
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlayButton(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(25.0),
      child: SizedBox(
        width: double.infinity,
        height: 55,
        child: ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.amberAccent,
            foregroundColor: Colors.black,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          onPressed: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const EndlessRageGame()),
          ),
          child: const Text(
            'CHƠI NGAY',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
          ),
        ),
      ),
    );
  }

  void _showLogoutConfirm(BuildContext context, FirebaseService service) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF203A43),
        title: const Text('Xác nhận', style: TextStyle(color: Colors.white)),
        content: const Text(
          'Bạn có muốn đăng xuất không?',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('HỦY'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            onPressed: () async {
              await service.logout();
              if (context.mounted) {
                Navigator.of(context).pushAndRemoveUntil(
                  MaterialPageRoute(builder: (_) => const LoginScreen()),
                  (route) => false,
                );
              }
            },
            child: const Text('ĐĂNG XUẤT'),
          ),
        ],
      ),
    );
  }
}
