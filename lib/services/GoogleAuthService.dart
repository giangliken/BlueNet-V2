import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config.dart';

class GoogleAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn(
    clientId: "682840647075-fgr64egcufpkp7i2vf5ldrtbossc9cqj.apps.googleusercontent.com",
  );
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("students");

  // Lấy thông tin người dùng hiện tại
  User? get currentUser => _auth.currentUser;

  // Stream theo dõi trạng thái đăng nhập
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Đăng nhập bằng Google
  Future<AuthResult> signInWithGoogleAndApi() async {
    try {
      // Bước 1: Đăng nhập Google
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      if (googleUser == null) {
        return AuthResult(
          status: AuthStatus.cancelled,
          message: "Đăng nhập bị hủy bởi người dùng",
        );
      }

      // Bước 2: Lấy idToken Google
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String? idToken = googleAuth.idToken;
      //print('id token ${idToken}' );

      if (idToken == null) {
        return AuthResult(
          status: AuthStatus.error,
          message: "Không lấy được idToken từ Google",
        );
      }

      // Bước 3: Gửi idToken lên API backend
      final response = await http.post(
        Uri.parse("${AppConfig.apiBaseUrl}/api/login-google"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({"idToken": idToken}),
      ).timeout(const Duration(seconds: 10));

      print("Google API Login Response: ${response.statusCode} - ${response.body}");

      // Bước 4: Xử lý response từ backend
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data["result"] == true) {
          final user = Map<String, dynamic>.from(data["user"] ?? {});
          user["accessToken"] = data["token"];
          user["refreshToken"] = data["refresh_token"];
          // Xử lý info user nếu cần
          return AuthResult(
            status: AuthStatus.success,
            userData: user,   // ĐÃ merge accessToken, refreshToken
            message: data["message"],
          );
        } else {
          return AuthResult(
            status: AuthStatus.unauthorized,
            message: data["message"] ?? "Đăng nhập thất bại",
          );
        }
      }
      else {
        // Backend trả lỗi code
        final data = jsonDecode(response.body);
        return AuthResult(
          status: AuthStatus.error,
          message: data["message"] ?? "Lỗi server: ${response.statusCode}",
        );
      }
    } on TimeoutException catch (_) {
      return AuthResult(
        status: AuthStatus.error,
        message: "Máy chủ không phản hồi, vui lòng thử lại sau.",
      );
    } on SocketException catch (_) {
      return AuthResult(
        status: AuthStatus.error,
        message: "Không có kết nối mạng hoặc máy chủ bị lỗi.",
      );
    } catch (e) {
      return AuthResult(
        status: AuthStatus.error,
        message: "Đã có lỗi xảy ra: $e",
      );
    }
  }

  Future<void> saveTokens(String accessToken, String refreshToken) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', accessToken);
    await prefs.setString('refreshToken', refreshToken);
  }

  // Đăng xuất
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }
}

// Enum để xác định trạng thái đăng nhập
enum AuthStatus {
  success,       // Đăng nhập thành công
  unauthorized,  // Email không được phép
  cancelled,     // Người dùng hủy đăng nhập
  error,         // Lỗi khác
}

// Class kết quả để trả về nhiều thông tin hơn
class AuthResult {
  final AuthStatus status;
  final String? message;
  final UserCredential? userCredential;
  final Map<String, dynamic>? userData;

  AuthResult({
    required this.status,
    this.message,
    this.userCredential,
    this.userData,
  });

  bool get isSuccess => status == AuthStatus.success;
}
