import 'package:bluenet/screens/student/LichThiTab.dart';
import 'package:bluenet/screens/student/LopHocPhan.dart';
import 'package:bluenet/screens/student/ThoiKhoaBieuTab.dart';
import 'package:bluenet/screens/teacher/HienThiLopGiangDay.dart';
import 'package:bluenet/screens/teacher/LichGiangDay.dart';
import 'package:bluenet/screens/teacher/ThongBao.dart';
import 'package:bluenet/screens/teacher/DanhSachNhomChat.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'student/VerifyFaceScreen.dart';
import '../config.dart';
import 'teacher/BluetoothScanScreen.dart';
import 'student/AttendanceCodeScreen.dart';
import 'student/BluetoothAdvertiseScreen.dart';
import 'student/DanhSachNhomChat.dart';
import 'student/XemDiemScreen.dart';

class HomeTab extends StatelessWidget {
  final String role;
  final Map<String, dynamic> userData;
  HomeTab({Key? key, required this.role, required this.userData}) : super(key: key);

  Future<String?> _getFaceTicket(BuildContext context) async {
    final result = await Navigator.push<Map<String, dynamic>?>(
      context,
      MaterialPageRoute(
        builder: (_) => VerifyFaceScreen(
          apiBaseUrl: AppConfig.apiBaseUrl,
          accessToken: userData['accessToken'],
        ),
      ),
    );

    if (result == null || result['ticketId'] == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Cần xác minh khuôn mặt để tiếp tục')),
      );
      return null;
    }
    return result['ticketId'] as String;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Trang chủ',
          style: TextStyle(
              fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Truy cập nhanh',
                style: TextStyle(
                    fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.all(10),
                child: AspectRatio(
                  aspectRatio: 3 / 2,
                  child: GridView.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    childAspectRatio: 1,
                    children: getQuickAccessItems(context),
                  ),
                ),

              ),
              const SizedBox(height: 20,),
              const Text(
                'Tin BlueNet',
                style: TextStyle(
                    fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 20,),

              const Text(
                'Hướng dẫn truy cập cổng thông tin nội bộ BlueNet',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                ),
                softWrap: true,
              ),
              Center(
                child: Image.asset(
                  'assets/images/Logo.png',
                  height: 250,
                  width: 250,
                ),
              ),


            ],
          ),
        ),
      ),
    );
  }

  List<Widget> getQuickAccessItems(BuildContext context) {
    if (role == 'Teacher') {
      return [
        buildQuickAccessItem(
          'Lớp học phần',
          'assets/icons/person-chalkboard-solid-full.svg',
              () {
            Navigator.push(
              context,
              //MaterialPageRoute(builder: (context) => Diemdanh()),
              MaterialPageRoute(builder: (context) => HienThiLopGiangDay(userData: userData)),
            );
          },
        ),
        buildQuickAccessItem(
          'Scan quảng bá',
          'assets/icons/search-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => BluetoothScanScreen()),
            );
          },
        ),
        buildQuickAccessItem(
          'Tạo thông báo',
          'assets/icons/push-notifications-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ThongBao(userData: userData)),
            );
          },
        ),
        buildQuickAccessItem(
          'Lịch giảng dạy',
          'assets/icons/calendar-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LichGiangDay(userData: userData)),
            );
          },
        ),
        buildQuickAccessItem(
          "Nhóm Chat",
          'assets/icons/group-chat-icon.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => TeacherClassListScreen(userData: userData),
              ),
            );
          },
        ),
      ];
    } else { // Sinh viên
      return [
        buildQuickAccessItem(
          'Thời khóa biểu',
          'assets/icons/calendar-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => TKBTab(userData: userData)),
            );
          },
        ),
        buildQuickAccessItem(
          'Lịch thi',
          'assets/icons/schedule-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LichThiTab(userData: userData)),
            );
          },
        ),
        buildQuickAccessItem(
          'Lớp học phần',
          'assets/icons/study-student-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LopHocPhanScreen(userData: userData,)),
            );
          },
        ),
        buildQuickAccessItem(
          'Xem điểm',
          'assets/icons/evaluation-exam-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => XemDiemScreen(
                  mssv: userData['mssv'],
                  token: userData['accessToken'],
                ),
              ),
            );
          },
        ),
        buildQuickAccessItem(
          'Điểm danh',
          'assets/icons/checklist-minimalistic-svgrepo-com.svg',
              () {
            showModalBottomSheet(
              context: context,
              shape: const RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (ctx) => Container(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text('Chọn phương thức điểm danh', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 16),
                      ListTile(
                        leading: const Icon(Icons.bluetooth, color: Colors.blue),
                        title: const Text('Điểm danh bằng Bluetooth'),
                        onTap: () async {
                          Navigator.pop(ctx); // Đóng bottomsheet
                          final ticketId = await _getFaceTicket(context);
                          if (ticketId == null) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BluetoothAdvertiseScreen(
                                userData: userData,
                                faceTicketId: ticketId,
                              ),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: const Icon(Icons.qr_code, color: Colors.green),
                        title: const Text('Điểm danh bằng QR'),
                        onTap: () async {
                          Navigator.pop(ctx);
                          final ticketId = await _getFaceTicket(context);
                          if (ticketId == null) return;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AttendanceCodeScreen(
                                userData: userData,
                                faceTicketId: ticketId,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),

        buildQuickAccessItem(
          "Nhóm Chat",
          'assets/icons/group-chat-icon.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => GroupChatListScreen(userData: userData),
              ),
            );
          },
        ),

      ];
    }
  }

  Widget buildQuickAccessItem(String title, String imagePath, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: imagePath.endsWith('.svg')
                ? SvgPicture.asset(imagePath, width: 45, height: 45) // Load SVG
                : Image.asset(imagePath, width: 45, height: 45), // Load PNG/JPG
          ),
          const SizedBox(height: 5),
          SizedBox(
            width: 90, // Điều chỉnh chiều rộng để tránh xuống dòng
            child: Text(
              title,
              style: const TextStyle(fontSize: 12), // Giảm kích thước nếu cần
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

}
