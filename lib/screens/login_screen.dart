import 'package:flutter/material.dart';
import 'package:tilt/screens/home_screen.dart';
import '../services/firebase_service.dart';
import 'game_screen.dart';

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  // Key để quản lý trạng thái của Form (dùng cho Validate)
  final _formKey = GlobalKey<FormState>();

  final _emailCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _confirmPassCtrl = TextEditingController();
  final _nameCtrl = TextEditingController();

  bool isLoginMode = true;
  bool isLoading = false; // Hiệu ứng loading khi đang gọi API

  final _firebaseService = FirebaseService();

  // Hàm xử lý Submit (Đăng nhập / Đăng ký)
  void _submit() async {
    // Kích hoạt validate toàn bộ Form
    if (!_formKey.currentState!.validate()) return;

    setState(() => isLoading = true);

    if (isLoginMode) {
      // Logic Đăng nhập
      final user = await _firebaseService.login(
        _emailCtrl.text.trim(),
        _passCtrl.text.trim(),
      );

      if (user != null && mounted) {
        // Tìm và sửa:
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        _showSnackBar('Sai email hoặc mật khẩu!');
      }
    } else {
      // Logic Đăng ký
      final user = await _firebaseService.register(
        _emailCtrl.text.trim(),
        _passCtrl.text.trim(),
        _nameCtrl.text.trim(),
      );

      if (user != null && mounted) {
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (_) => const HomeScreen()),
        );
      } else {
        _showSnackBar('Đăng ký thất bại. Email có thể đã tồn tại!');
      }
    }

    setState(() => isLoading = false);
  }

  // Popup Quên mật khẩu
  void _showForgotPasswordDialog() {
    final resetEmailCtrl = TextEditingController(text: _emailCtrl.text);

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF203A43),
        title: const Text(
          'Khôi phục mật khẩu',
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Nhập email của bạn để nhận liên kết đặt lại mật khẩu.',
              style: TextStyle(color: Colors.white70),
            ),
            const SizedBox(height: 15),
            TextField(
              controller: resetEmailCtrl,
              style: const TextStyle(color: Colors.black),
              decoration: InputDecoration(
                filled: true,
                fillColor: Colors.white,
                hintText: 'Email của bạn',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Hủy', style: TextStyle(color: Colors.white54)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amberAccent,
              foregroundColor: Colors.black,
            ),
            onPressed: () async {
              if (resetEmailCtrl.text.isEmpty ||
                  !resetEmailCtrl.text.contains('@')) {
                _showSnackBar('Vui lòng nhập email hợp lệ!');
                return;
              }
              Navigator.pop(context); // Đóng popup

              bool success = await _firebaseService.resetPassword(
                resetEmailCtrl.text.trim(),
              );
              if (success) {
                _showSnackBar(
                  'Đã gửi email khôi phục. Vui lòng kiểm tra hộp thư!',
                );
              } else {
                _showSnackBar('Lỗi khi gửi email. Vui lòng thử lại!');
              }
            },
            child: const Text('Gửi Email'),
          ),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _passCtrl.dispose();
    _confirmPassCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F2027),
      body: Center(
        child: SingleChildScrollView(
          // Dùng SingleChildScrollView để không bị lỗi UI khi mở bàn phím
          padding: const EdgeInsets.all(24.0),
          child: Form(
            key: _formKey, // Gắn key cho Form
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.gamepad, size: 60, color: Colors.amberAccent),
                const SizedBox(height: 10),
                const Text(
                  'RAGE GRID',
                  style: TextStyle(
                    color: Colors.amberAccent,
                    fontSize: 32,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 2,
                  ),
                ),
                const SizedBox(height: 40),

                // TRƯỜNG NHẬP TÊN (Chỉ hiện khi Đăng ký)
                if (!isLoginMode) ...[
                  TextFormField(
                    controller: _nameCtrl,
                    decoration: _inputDeco('Tên hiển thị', Icons.person),
                    validator: (value) =>
                        value!.isEmpty ? 'Vui lòng nhập tên hiển thị' : null,
                  ),
                  const SizedBox(height: 15),
                ],

                // TRƯỜNG NHẬP EMAIL
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _inputDeco('Email', Icons.email),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập email';
                    }
                    if (!RegExp(
                      r"^[a-zA-Z0-9.a-zA-Z0-9.!#$%&'*+-/=?^_`{|}~]+@[a-zA-Z0-9]+\.[a-zA-Z]+",
                    ).hasMatch(value)) {
                      return 'Email không hợp lệ';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // TRƯỜNG NHẬP MẬT KHẨU
                TextFormField(
                  controller: _passCtrl,
                  obscureText: true,
                  decoration: _inputDeco('Mật khẩu', Icons.lock),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Vui lòng nhập mật khẩu';
                    }
                    if (value.length < 6) {
                      return 'Mật khẩu phải có ít nhất 6 ký tự';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 15),

                // TRƯỜNG XÁC NHẬN MẬT KHẨU (Chỉ hiện khi Đăng ký)
                if (!isLoginMode) ...[
                  TextFormField(
                    controller: _confirmPassCtrl,
                    obscureText: true,
                    decoration: _inputDeco(
                      'Nhập lại mật khẩu',
                      Icons.lock_outline,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Vui lòng xác nhận mật khẩu';
                      }
                      if (value != _passCtrl.text) return 'Mật khẩu không khớp';
                      return null;
                    },
                  ),
                  const SizedBox(height: 15),
                ],

                // NÚT QUÊN MẬT KHẨU (Chỉ hiện khi Đăng nhập)
                if (isLoginMode)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      onPressed: _showForgotPasswordDialog,
                      child: const Text(
                        'Quên mật khẩu?',
                        style: TextStyle(color: Colors.cyanAccent),
                      ),
                    ),
                  ),

                const SizedBox(height: 20),

                // NÚT SUBMIT
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black87,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    onPressed: isLoading ? null : _submit,
                    child: isLoading
                        ? const CircularProgressIndicator(color: Colors.black)
                        : Text(
                            isLoginMode ? 'ĐĂNG NHẬP' : 'TẠO TÀI KHOẢN',
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),

                const SizedBox(height: 20),

                // CHUYỂN ĐỔI CHẾ ĐỘ LOGIN / REGISTER
                TextButton(
                  onPressed: () {
                    setState(() {
                      isLoginMode = !isLoginMode;
                      _formKey.currentState
                          ?.reset(); // Reset các lỗi đỏ khi chuyển chế độ
                    });
                  },
                  child: RichText(
                    text: TextSpan(
                      text: isLoginMode
                          ? 'Chưa có tài khoản? '
                          : 'Đã có tài khoản? ',
                      style: const TextStyle(color: Colors.white70),
                      children: [
                        TextSpan(
                          text: isLoginMode ? 'Đăng ký ngay' : 'Đăng nhập',
                          style: const TextStyle(
                            color: Colors.amberAccent,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  // Widget phụ để tạo UI chuẩn cho ô nhập liệu
  InputDecoration _inputDeco(String hint, IconData icon) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white,
      hintText: hint,
      prefixIcon: Icon(icon, color: Colors.grey),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
      errorStyle: const TextStyle(
        color: Colors.redAccent,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
