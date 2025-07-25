import 'dart:convert';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  void _changePassword() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();

    String? userDataString = prefs.getString('userData');
    if (userDataString == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không tìm thấy dữ liệu người dùng')),
      );
      return;
    }

    Map<String, dynamic> userData = jsonDecode(userDataString);

    // Kiểm tra dữ liệu hợp lệ
    String oldPassword = _oldPasswordController.text.trim();
    String newPassword = _newPasswordController.text.trim();
    String confirmPassword = _confirmPasswordController.text.trim();

    if (oldPassword.isEmpty || newPassword.isEmpty || confirmPassword.isEmpty) {
      _showMessage('Vui lòng nhập đầy đủ thông tin');
      return;
    }

    if (!userData.containsKey('password') || oldPassword != userData['password']) {
      _showMessage('Mật khẩu cũ không chính xác');
      return;
    }

    if (newPassword != confirmPassword) {
      _showMessage('Mật khẩu mới và xác nhận không khớp');
      return;
    }

    try {
      // Cập nhật mật khẩu trên Firebase
      DatabaseReference dbRef = FirebaseDatabase.instance.ref('students');
      await dbRef.child(userData['mssv']).update({'password': newPassword});

      // Cập nhật lại `SharedPreferences`
      userData['password'] = newPassword;
      prefs.setString('userData', jsonEncode(userData));

      _showMessage('Đổi mật khẩu thành công', isSuccess: true);
      // Quay về sau khi hiển thị thông báo
      Future.delayed(Duration(seconds: 1), () {
      Navigator.pop(context);
      });
      Navigator.pop(context);


      // Xóa dữ liệu nhập
      _oldPasswordController.clear();
      _newPasswordController.clear();
      _confirmPasswordController.clear();
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Lỗi đổi mật khẩu: $e')),
      );
    }
  }

  void _showMessage(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
      ),
    );
  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Đổi mật khẩu", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.black)),
        backgroundColor: Colors.white,
        iconTheme: IconThemeData(color: Colors.black),
      ),
      body: Padding(

        padding: EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("Mật khẩu hiện tại",style: TextStyle(fontSize: 16,color: Colors.black,fontWeight: FontWeight.bold),),
            TextField(
              controller: _oldPasswordController,
              obscureText: true,
              decoration: InputDecoration(hintText: "Mật khẩu hiện tại"),
              style: TextStyle(fontSize: 14)
            ),
            SizedBox(height: 12),
            Text("Mật khẩu mới",style: TextStyle(fontSize: 16,color: Colors.black,fontWeight: FontWeight.bold),),
            TextField(
              controller: _newPasswordController,
              obscureText: true,
              decoration: InputDecoration(hintText: "Mật khẩu mới"),
                style: TextStyle(fontSize: 14)

            ),
            SizedBox(height: 12),
            Text("Nhập lại mật khẩu mới",style: TextStyle(fontSize: 16,color: Colors.black,fontWeight: FontWeight.bold),),
            TextField(
              controller: _confirmPasswordController,
              obscureText: true,
              decoration: InputDecoration(hintText: "Nhập lại mật khẩu mới"),
                style: TextStyle(fontSize: 14)

            ),
            SizedBox(height: 20),
            SizedBox(
              width: double.infinity, // Chiều rộng bằng màn hình
              child: ElevatedButton(
                onPressed: _changePassword,
                child: Text("Xác nhận"),
                style: ElevatedButton.styleFrom(
                  alignment: Alignment.center,
                  //padding: EdgeInsets.symmetric(vertical: 16), // Tăng chiều cao nút
                  backgroundColor: Colors.blue,
                  foregroundColor: Colors.white,
                  shadowColor: Colors.transparent,
                  elevation: 0,
                  side: BorderSide(color: Colors.grey.shade300, width: 1),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            )

          ],
        ),
      ),
    );
  }
}

