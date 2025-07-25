import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

class ResetPasswordScreen extends StatefulWidget {
  final String? oobCode;

  ResetPasswordScreen({Key? key, required this.oobCode}) : super(key: key);

  @override
  _ResetPasswordScreenState createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController newPasswordController = TextEditingController();
  final TextEditingController confirmPasswordController = TextEditingController();
  String? _errorMessage;
  bool _isLoading = false;

  Future<void> _resetPassword() async {
    if (_isLoading) return;

    if (newPasswordController.text != confirmPasswordController.text) {
      setState(() {
        _errorMessage = "Mật khẩu không khớp.";
      });
      return;
    }

    setState(() {
      _errorMessage = null;
      _isLoading = true;
    });

    try {
      if (widget.oobCode != null) {
        await FirebaseAuth.instance.confirmPasswordReset(
          code: widget.oobCode!,
          newPassword: newPasswordController.text,
        );
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Mật khẩu đã được đặt lại thành công!')),
        );
        // Sau khi đặt lại mật khẩu thành công, bạn có thể chuyển hướng người dùng đến màn hình đăng nhập
        Navigator.pushReplacementNamed(context, '/login'); // Thay '/login' bằng route đăng nhập của bạn
      } else {
        setState(() {
          _errorMessage = "Mã xác nhận không hợp lệ.";
        });
      }
    } on FirebaseAuthException catch (e) {
      setState(() {
        _errorMessage = "Lỗi khi đặt lại mật khẩu: ${e.message}";
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Đặt lại mật khẩu")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            TextField(
              controller: newPasswordController,
              obscureText: true,
              decoration: InputDecoration(labelText: "Mật khẩu mới"),
            ),
            SizedBox(height: 16),
            TextField(
              controller: confirmPasswordController,
              obscureText: true,
              decoration: InputDecoration(labelText: "Xác nhận mật khẩu mới"),
            ),
            SizedBox(height: 16),
            if (_errorMessage != null)
              Text(
                _errorMessage!,
                style: TextStyle(color: Colors.red),
              ),
            SizedBox(height: 16),
            ElevatedButton(
              onPressed: _isLoading ? null : _resetPassword,
              child: _isLoading
                  ? CircularProgressIndicator()
                  : Text("Đặt lại mật khẩu"),
            ),
          ],
        ),
      ),
    );
  }
}