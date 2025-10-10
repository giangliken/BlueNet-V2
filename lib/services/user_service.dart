// lib/services/user_service.dart

import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class UserService {
  /// Lấy dữ liệu user đã lưu ở SharedPreferences (nếu có)
  static Future<Map<String, dynamic>?> getUserData() async {
    final prefs = await SharedPreferences.getInstance();
    final isLoggedIn = prefs.getBool('isLoggedIn') ?? false;
    if (!isLoggedIn) return null;

    final userDataString = prefs.getString('userData');
    if (userDataString == null) return null;
    return jsonDecode(userDataString);
  }

  /// Xóa dữ liệu user khỏi SharedPreferences (dùng cho logout)
  static Future<void> clearUserData() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('userData');
    await prefs.remove('accessToken');
    await prefs.remove('refreshToken');
    await prefs.setBool('isLoggedIn', false);
  }
}
