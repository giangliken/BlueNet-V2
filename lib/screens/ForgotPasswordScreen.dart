import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ForgotPasswordScreen extends StatefulWidget {
  @override
  _ForgotPasswordScreenState createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController emailController = TextEditingController();
  final FirebaseAuth _auth = FirebaseAuth.instance;


  //Quên mật khẩu
  void onForgotPassword(String email) async {
    String? userId = await getUserIdByEmail(email);

    if (userId != null) {
      await sendPasswordResetEmail(email);
      print("Vui lòng kiểm tra email để đặt lại mật khẩu.");
    } else {
      _showMessage('Email không tồn tại trong hệ thống.',);
      //print("Email không tồn tại trong hệ thống.");
    }
  }

  //Lấy id người dùng dựa vào email
  Future<String?> getUserIdByEmail(String email) async {
    final databaseRef = FirebaseDatabase.instance.ref("students");

    DatabaseEvent event = await databaseRef.once();
    DataSnapshot snapshot = event.snapshot;

    if (snapshot.value != null && snapshot.value is Map) {
      Map<dynamic, dynamic> students = snapshot.value as Map;

      for (var entry in students.entries) {
        if (entry.value["email"] == email) {
          return entry.key; // Trả về userId nếu tìm thấy
        }
      }
    }
    return null; // Trả về null nếu không tìm thấy email
  }

  //gửi email khôi phục mật khẩu
  Future<void> sendPasswordResetEmail(String email) async {
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: email);
      _showMessage('Đã gửi email đặt lại mật khẩu!', isSuccess: true);
    } on FirebaseAuthException catch (e) {
      if (e.code == 'user-not-found') {
        _showMessage('Không tìm thấy người dùng với email này.');
      } else {
        _showMessage('Lỗi khi gửi email: ${e.message}');
      }
    } catch (e) {
      _showMessage('Đã xảy ra lỗi: $e');
    }
  }


  void _showMessage(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: isSuccess? Colors.green : Colors.red),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Quên mật khẩu")),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: "Nhập email",
                border: OutlineInputBorder(),
              ),
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: () {
                onForgotPassword(emailController.text);
              },
              child: Text("Gửi yêu cầu đặt lại mật khẩu"),
            ),
          ],
        ),
      ),
    );
  }
}