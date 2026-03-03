import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class FirebaseService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // 1. Đăng ký tài khoản
  Future<User?> register(
    String email,
    String password,
    String displayName,
  ) async {
    try {
      UserCredential cred = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      // Lưu tên hiển thị
      await cred.user?.updateDisplayName(displayName);

      // Tạo một document trắng cho user trong Firestore
      await _db.collection('users').doc(cred.user?.uid).set({
        'displayName': displayName,
        'email': email,
        'highestLevel': 0, // Điểm cao nhất mặc định là 0
        'createdAt': FieldValue.serverTimestamp(),
      });
      return cred.user;
    } catch (e) {
      print("Lỗi đăng ký: $e");
      return null;
    }
  }

  // 2. Đăng nhập
  Future<User?> login(String email, String password) async {
    try {
      UserCredential cred = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      return cred.user;
    } catch (e) {
      print("Lỗi đăng nhập: $e");
      return null;
    }
  }

  // 3. Đăng xuất
  Future<void> logout() async {
    await _auth.signOut();
  }

  // 4. Lưu điểm cao nhất (Chỉ cập nhật nếu điểm mới cao hơn điểm cũ)
  Future<void> saveHighScore(int levelReached) async {
    User? user = _auth.currentUser;
    if (user == null) return;

    DocumentReference userDoc = _db.collection('users').doc(user.uid);
    DocumentSnapshot docSnap = await userDoc.get();

    if (docSnap.exists) {
      int currentHigh = docSnap.get('highestLevel') ?? 0;
      if (levelReached > currentHigh) {
        await userDoc.update({'highestLevel': levelReached});
      }
    }
  }

  // 5. Lấy danh sách Bảng xếp hạng (Top 10)
  Stream<QuerySnapshot> getLeaderboard() {
    return _db
        .collection('users')
        .orderBy('highestLevel', descending: true)
        .limit(10)
        .snapshots();
  }

  // 6. Gửi email khôi phục mật khẩu
  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email);
      return true;
    } catch (e) {
      print("Lỗi gửi email khôi phục: $e");
      return false;
    }
  }

  User? get currentUser => _auth.currentUser;
}
