import 'package:bluenet/screens/Login.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ChangePasswordScreen.dart';
import '../NotificationSettingScreen.dart';

import 'home_screen.dart';

class SettingTab extends StatelessWidget {
  final Map<String, dynamic> userData;
  final VoidCallback onGoAccountTab; // Nhận hàm từ T
  SettingTab({required this.userData,required this.onGoAccountTab});

  @override

  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.black), // Icon quay lại
          onPressed: () {
            Navigator.pop(context); // Đóng SettingTab trước
            Future.delayed(Duration(milliseconds: 200), () {
              onGoAccountTab(); // Gọi hàm quay về AccountTab
            });
          },
        ),
        title: const Text(
          'Cài đặt',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start, // Căn trái toàn bộ
            children: [
              SizedBox(
                width: double.infinity, // Rộng bằng màn hình
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => ChangePasswordScreen(userData: userData,)),
                    );
                  },
                  icon: Icon(Icons.lock, size: 16, color: Colors.black),
                  label: Text(
                    'Đổi mật khẩu',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                  style: ElevatedButton.styleFrom(
                    alignment: Alignment.centerLeft, // Căn trái nội dung
                    padding: EdgeInsets.symmetric(horizontal: 12), // Tạo khoảng cách mép trái
                    backgroundColor: Colors.transparent, // Nền trong suốt
                    shadowColor: Colors.transparent, // Xóa bóng
                    elevation: 0, // Xóa hiệu ứng nổi
                    side: BorderSide(color: Colors.grey.shade300, width: 1), // Viền nhẹ màu xám
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10), // Bo góc nhẹ
                    ),
                    //
                    //
                  )
                ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => NotificationSettingScreen()),
                    );
                  },
                  icon: Icon(Icons.notifications, size: 16, color: Colors.black),
                  label: Text(
                    'Cài đặt thông báo',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                  style: ElevatedButton.styleFrom(
                    alignment: Alignment.centerLeft,
                    padding: EdgeInsets.symmetric(horizontal: 12),
                    backgroundColor: Colors.transparent,
                    shadowColor: Colors.transparent,
                    elevation: 0,
                    side: BorderSide(color: Colors.grey.shade300, width: 1),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              SizedBox(height: 20),
              const SizedBox(height: 20),
              Align(
                alignment: Alignment.bottomCenter,
                child: SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      SharedPreferences prefs = await SharedPreferences.getInstance();
                      await prefs.remove('userData');
                      await prefs.remove('isLoggedIn');

                      Navigator.pushAndRemoveUntil(
                        context,
                        MaterialPageRoute(builder: (context) => LoginScreen()),
                            (Route<dynamic> route) => false, // Xóa toàn bộ route cũ
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                    ),
                    icon: SvgPicture.asset(
                      'assets/icons/logout-2-svgrepo-com.svg',
                      height: 24,
                      width: 24,
                    ),
                    label: const Text('Đăng xuất', style: TextStyle(fontSize: 14, color: Colors.red)),
                  ),
                ),
              ),

            ],
          ),
        ),
      ),
    );
  }
}
