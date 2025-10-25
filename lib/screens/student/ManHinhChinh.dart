import 'package:flutter/material.dart';
import 'TrangChuTab.dart';
import 'ThoiKhoaBieuTab.dart';
import 'package:bluenet/screens/student/AccountTab.dart';
import 'package:bluenet/screens/student/ThongBaoTab.dart';
import 'package:bluenet/screens/teacher/LichGiangDay.dart';

class T extends StatefulWidget {
  final Map<String, dynamic> userData;

  const T({Key? key, required this.userData}) : super(key: key);

  @override
  _TState createState() => _TState();
}

class _TState extends State<T> {
  int _currentIndex = 0;
  late List<Widget> _screens;
  late List<BottomNavigationBarItem> _navItems;
  late String role;

  @override
  void initState() {
    super.initState();
    role = widget.userData['role'] ?? 'Unknown'; // Nếu không có vai trò thì mặc định không có quyền

    if (role == 'Teacher') {
      _screens = [
        HomeTab(role: role, userData: widget.userData,),
        //LichGiangDay(userData: widget.userData),
        AccountTab(
          userData: widget.userData,
          onGoAccountTab: onGoAccountTab, // Đảm bảo callback chính xác
        ),
      ];
      _navItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Trang chủ'),
        //BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'Lịch giảng dạy'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Tài khoản'),
      ];
    } else {
      // Dành cho sinh viên
      _screens = [
        HomeTab(role: role,userData: widget.userData,),
        TKBTab(userData: widget.userData,),
        ThongBaoScreen(userData: widget.userData,),
        AccountTab(
          userData: widget.userData,
          onGoAccountTab: onGoAccountTab, // Đảm bảo callback chính xác
        ),
      ];
      _navItems = const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Trang chủ'),
        BottomNavigationBarItem(icon: Icon(Icons.calendar_today), label: 'TKB'),
        BottomNavigationBarItem(icon: Icon(Icons.notifications), label: 'Thông báo'),
        BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Tài khoản'),
      ];
    }
  }

  // Chuyển về tab Home
  void onGoHome() {
    setState(() {
      _currentIndex = 0;
    });
  }

  // Chuyển về tab Account
  void onGoAccountTab() {
    setState(() {
      _currentIndex = (role == 'Admin') ? 2 : 3; // Điều chỉnh cho phù hợp với vai trò
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: _navItems, // Load danh sách item theo vai trò

        selectedItemColor: Colors.blue,  // Màu biểu tượng khi được chọn
        unselectedItemColor: Colors.grey,  // Màu biểu tượng khi chưa chọn
        backgroundColor: Colors.white, // Màu nền của thanh điều hướng
        type: BottomNavigationBarType.fixed, // Đảm bảo các biểu tượng hiển thị rõ ràng

      ),
    );
  }
}
