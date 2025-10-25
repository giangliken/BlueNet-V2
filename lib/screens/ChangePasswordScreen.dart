import 'dart:convert';
import 'package:bluenet/extensions/snackbar_extension.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';
import '../../services/network.dart';

class ChangePasswordScreen extends StatefulWidget {
  final Map<String, dynamic> userData;

  ChangePasswordScreen({required this.userData});

  @override
  _ChangePasswordScreenState createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _changePassword() async {
    final prefs = await SharedPreferences.getInstance();

    Map<String, dynamic> userData = {};
    final userDataString = prefs.getString('userData');
    if (userDataString != null) {
      userData = jsonDecode(userDataString) as Map<String, dynamic>;
    } else {
      userData = widget.userData;
    }

    final oldPassword = _oldPasswordController.text.trim();
    final newPassword = _newPasswordController.text.trim();
    final confirmPassword = _confirmPasswordController.text.trim();

    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      context.showMessage('Vui lòng nhập đầy đủ thông tin');
      return;
    }
    if (newPassword != confirmPassword) {
      context.showMessage('Mật khẩu mới và xác nhận không khớp');
      return;
    }

    final token = (userData['accessToken'] ?? widget.userData['accessToken'])?.toString() ?? '';
    if (token.isEmpty) {
      context.showMessage('Thiếu token đăng nhập');
      return;
    }

    try {
      final res = await dio.post(
        '${AppConfig.apiBaseUrl}/api/change-password',
        data: {
          "currentPassword": oldPassword,
          "newPassword": newPassword,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (res.statusCode == 200 || res.statusCode == 204) {
        if (userData.containsKey('password')) {
          userData['password'] = newPassword;
          await prefs.setString('userData', jsonEncode(userData));
        }
        context.showMessage('Đổi mật khẩu thành công', isSuccess: true);
        await Future.delayed(const Duration(milliseconds: 900));
        if (!mounted) return;
        Navigator.of(context).pop();

        _oldPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      } else {
        final msg = (res.data is Map && res.data['message'] is String)
            ? res.data['message'] as String
            : 'Đổi mật khẩu thất bại (${res.statusCode})';
        context.showMessage(msg);
      }
    } on DioException catch (e) {
      String msg = 'Lỗi không xác định';
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        msg = 'Hết thời gian chờ, máy chủ không phản hồi';
      } else if (e.response != null) {
        final data = e.response?.data;
        if (data is Map && data['message'] is String) {
          msg = data['message'] as String;
        } else {
          msg = 'Máy chủ trả về lỗi: ${e.response?.statusCode}';
        }
      } else {
        msg = 'Mất kết nối mạng hoặc không xác định';
      }
      context.showMessage(msg);
    } catch (e) {
      context.showMessage('Đã xảy ra lỗi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        title: const Text(
          "Đổi mật khẩu",
          style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black),
        ),
        backgroundColor: Colors.white,
        iconTheme: const IconThemeData(color: Colors.black),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            16 + MediaQuery.of(context).viewInsets.bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text("Mật khẩu hiện tại",
                  style: TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold)),
              TextField(
                controller: _oldPasswordController,
                obscureText: true,
                decoration: const InputDecoration(hintText: "Mật khẩu hiện tại"),
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              const Text("Mật khẩu mới",
                  style: TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold)),
              TextField(
                controller: _newPasswordController,
                obscureText: true,
                decoration: const InputDecoration(hintText: "Mật khẩu mới"),
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 12),
              const Text("Nhập lại mật khẩu mới",
                  style: TextStyle(fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold)),
              TextField(
                controller: _confirmPasswordController,
                obscureText: true,
                decoration: const InputDecoration(hintText: "Nhập lại mật khẩu mới"),
                style: const TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _changePassword,
                  style: ElevatedButton.styleFrom(
                    alignment: Alignment.center,
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    side: BorderSide(color: Colors.grey.shade300, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  child: const Text("Xác nhận"),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
