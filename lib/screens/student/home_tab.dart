import 'package:bluenet/screens/student/LichThiTab.dart';
import 'package:bluenet/screens/student/LopHocPhan.dart';
import 'package:bluenet/screens/student/cac_buoi_ddd.dart';
import 'package:bluenet/screens/student/danh_sach_lop_ddd.dart';
import 'package:bluenet/screens/student/ThoiKhoaBieuTab.dart';
import 'package:bluenet/screens/teacher/HienThiLopDiemDanh.dart';
import 'package:bluenet/screens/teacher/LichGiangDay.dart';
import 'package:bluenet/screens/teacher/ThongBao.dart';
import 'package:bluenet/screens/teacher/diemdanh.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import '../teacher/BluetoothScanScreen.dart';
import 'AttendanceCodeScreen.dart';
import 'BluetoothAdvertiseScreen.dart';
import 'CustomQRScannerScreen.dart';
import 'DanhSachNhomChat.dart';
import 'XemDiemScreen.dart';

class HomeTab extends StatelessWidget {
  final String role;
  final Map<String, dynamic> userData; // Thêm userData vào constructor
  HomeTab({Key? key, required this.role, required this.userData}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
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
              Text(
                'Truy cập nhanh',
                style: TextStyle(
                    fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20),
              Container(
                decoration: BoxDecoration(
                  border: Border.all(color: Colors.grey.shade300),
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: EdgeInsets.all(10),
                child: AspectRatio(
                  aspectRatio: 3 / 2,
                  child: GridView.count(
                    crossAxisCount: 3,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    shrinkWrap: true,
                    physics: NeverScrollableScrollPhysics(),
                    childAspectRatio: 1,
                    children: getQuickAccessItems(context),
                  ),
                ),

              ),
              SizedBox(height: 20,),
              Text(
                'Tin BlueNet',
                style: TextStyle(
                    fontSize: 16, color: Colors.black, fontWeight: FontWeight.bold),
              ),
              SizedBox(height: 20,),

              Text(
                'Hướng dẫn truy cập cổng thông tin nội bộ BlueNet',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.black,
                  //fontWeight: FontWeight.bold,
                ),
                softWrap: true, // mặc định là true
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

// Hàm trả về danh sách widget theo quyền
  List<Widget> getQuickAccessItems(BuildContext context) {
    if (role == 'Teacher') {
      return [
        buildQuickAccessItem(
          'Điểm danh',
          'assets/icons/checklist-minimalistic-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              //MaterialPageRoute(builder: (context) => Diemdanh()), // Chuyển đến trang Điểm danh
              MaterialPageRoute(builder: (context) => HienThiLopGiangDay(userData: userData)), // Chuyển đến trang Điểm danh
            );

          },
        ),
        // buildQuickAccessItem(
        //   'Lịch giảng dạy',
        //   'assets/icons/study-student-svgrepo-com.svg',
        //       () {
        //     Navigator.push(
        //       context,
        //       MaterialPageRoute(builder: (context) => LichGiangDay(userData: userData)), // Chuyển đến trang Điểm danh
        //     );
        //
        //   },
        //
        // ),
        buildQuickAccessItem(
          'Scan quảng bá',
          'assets/icons/checklist-minimalistic-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => BluetoothScanScreen()), // Chuyển đến trang Điểm danh
            );

          },
        ),
        buildQuickAccessItem(
          'Tạo thông báo',
          'assets/icons/push-notifications-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => ThongBao(userData: userData)), // Chuyển đến trang Điểm danh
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
              MaterialPageRoute(builder: (context) => TKBTab(userData: userData)), // Chuyển đến trang Thời khóa biểu
            );
          },
        ),
        buildQuickAccessItem(
          'Lịch thi',
          'assets/icons/schedule-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LichThiTab(userData: userData)), // Chuyển đến trang Lịch thi
            );
          },
        ),
        buildQuickAccessItem(
          'Lớp học phần',
          'assets/icons/study-student-svgrepo-com.svg',
              () {
            Navigator.push(
              context,
              MaterialPageRoute(builder: (context) => LopHocPhanScreen(userData: userData,)), // Chuyển đến trang Lịch thi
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
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              builder: (ctx) => Container(
                color: Colors.white,
                child: Padding(
                  padding: const EdgeInsets.all(24.0),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text('Chọn phương thức điểm danh', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                      const SizedBox(height: 16),
                      ListTile(
                        leading: Icon(Icons.bluetooth, color: Colors.blue),
                        title: Text('Điểm danh bằng Bluetooth'),
                        onTap: () {
                          Navigator.pop(ctx); // Đóng bottomsheet
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => BluetoothAdvertiseScreen(userData: userData),
                            ),
                          );
                        },
                      ),
                      ListTile(
                        leading: Icon(Icons.qr_code, color: Colors.green),
                        title: Text('Điểm danh bằng QR'),
                        onTap: () {
                          Navigator.pop(ctx);
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => AttendanceCodeScreen(userData: userData,),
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
            padding: EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.grey.shade200,
              borderRadius: BorderRadius.circular(10),
            ),
            child: imagePath.endsWith('.svg')
                ? SvgPicture.asset(imagePath, width: 45, height: 45) // Load SVG
                : Image.asset(imagePath, width: 45, height: 45), // Load PNG/JPG
          ),
          SizedBox(height: 5),
          SizedBox(
            width: 90, // Điều chỉnh chiều rộng để tránh xuống dòng
            child: Text(
              title,
              style: TextStyle(fontSize: 12), // Giảm kích thước nếu cần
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
