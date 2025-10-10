import 'package:bluenet/screens/Login.dart';
import 'package:bluenet/screens/student/setting_tab.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../config.dart';

class AccountTab extends StatefulWidget {
  final Map<String, dynamic> userData;
  final VoidCallback onGoAccountTab;

  AccountTab({required this.userData, required this.onGoAccountTab});

  @override
  _AccountTabState createState() => _AccountTabState();
}

class _AccountTabState extends State<AccountTab> {
  final TextEditingController _bluetoothIdController = TextEditingController();
  late String userRole;

  @override
  void initState() {
    super.initState();
    userRole = widget.userData['role'] ?? 'Student';
    //print(userRole);
  }

  @override
  void dispose() {
    _bluetoothIdController.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    if (userRole == "admin") {
      return Scaffold(
        //appBar: AppBar(title: Text("Admin Panel")),
        body: _buildAdminView(),
      );
    } else if (userRole == "Student") {
      return _buildStudentView(); // Trả về Scaffold đã có sẵn trong _buildStudentView()
    } else if (userRole == "Teacher") {
      return Scaffold(
        //appBar: AppBar(title: Text("Teacher Dashboard")),
        body: _buildTeacherView(),
      );
    }
    return Scaffold(
      body: Center(child: Text("Không xác định vai trò người dùng")),
    );
  }

  String getAvatarUrl(String? avatarPath) {
    if (avatarPath == null || avatarPath.isEmpty) {
      // fallback avatar mặc định nếu không có hình
      return "https://api.dicebear.com/6.x/personas/svg?seed=default";
    }
    if (avatarPath.startsWith('http')) return avatarPath;
    // Ghép domain config của bạn vào
    return "${AppConfig.apiBaseUrl}$avatarPath";
  }



  // Widget tái sử dụng để hiển thị thông tin tài khoản
  Widget _buildInfoCard(String title, String value, String description, {bool isHighlighted = false}) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Padding(
        padding: const EdgeInsets.only(top: 8.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            border: Border.all(color: Colors.grey.shade300),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              RichText(
                text: TextSpan(
                  children: [
                    TextSpan(
                      text: "",
                      style: const TextStyle(fontSize: 14, color: Colors.black),
                    ),
                    TextSpan(
                      text: value.trim(),
                      style: TextStyle(
                        fontSize: 14,
                        color: isHighlighted ? Colors.red : Colors.black,
                        fontWeight: isHighlighted ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 4),
              Text(description, style: const TextStyle(fontSize: 10)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAdminView() {
    return Column(
      children: [
        _buildInfoCard("Admin Dashboard", "Quản lý hệ thống", "Chức năng dành cho quản trị viên"),
        ElevatedButton(
          onPressed: () {
            // Chuyển đến trang quản lý người dùng
          },
          child: Text("Quản lý tài khoản"),
        ),
      ],
    );
  }

  Widget _buildStudentView() {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Tài khoản',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingTab(userData: widget.userData,onGoAccountTab: widget.onGoAccountTab),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Center(
                child: Container(
                  height: 150,
                  width: 150,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: getAvatarUrl(widget.userData['avatar']),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const CircularProgressIndicator(),
                      errorWidget: (context, url, error) => Image.asset('assets/images/User.jpg'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "${widget.userData['hoSv'] ?? ''} ${widget.userData['tenSv'] ?? ''}".trim(),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _buildInfoCard("", widget.userData['mssv'] ?? '', "Tài khoản truy cập cổng thông tin BlueNet"),
              _buildInfoCard("", widget.userData['email'] ?? '', "Email dùng để khôi phục mật khẩu và nhận thông báo"),
              _buildInfoCard("", widget.userData['deviceId'] ?? '', "Mã này dùng cho mục đích điểm danh và nhận dạng", isHighlighted: true),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeacherView() {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Tài khoản',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.settings, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => SettingTab(userData: widget.userData,onGoAccountTab: widget.onGoAccountTab),
                ),
              );
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Center(
                child: Container(
                  height: 150,
                  width: 150,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                  ),
                  child: ClipOval(
                    child: CachedNetworkImage(
                      imageUrl: getAvatarUrl(widget.userData['avatar']),
                      fit: BoxFit.cover,
                      placeholder: (context, url) => const CircularProgressIndicator(),
                      errorWidget: (context, url, error) => Image.asset('assets/images/User.jpg'),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                "${widget.userData['hoGV'] ?? ''} ${widget.userData['tenGV'] ?? ''}".trim(),
                style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _buildInfoCard("",widget.userData['username'] ?? '', "Tài khoản truy cập cổng thông tin BlueNet"),
              _buildInfoCard("",widget.userData['email'] ?? '', "Email dùng để khôi phục mật khẩu và nhận thông báo"),
              _buildInfoCard("", widget.userData['deviceId'] ?? '', "Mã này dùng cho mục đích điểm danh và nhận dạng", isHighlighted: true),



            ],
          ),
        ),
      ),
    );
  }
}


