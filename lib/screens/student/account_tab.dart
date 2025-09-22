import 'package:bluenet/screens/Login.dart';
import 'package:bluenet/screens/student/setting_tab.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shared_preferences/shared_preferences.dart';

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
    //Lấy giá trị doituong trong database, mặc định là sinh viên
    userRole = widget.userData['doituong'] ?? 'sinh viên';
    // Lấy giá trị Bluetooth ID từ userData nếu có
    _bluetoothIdController.text = widget.userData['bluetoothId'] ?? '';
  }

  @override
  void dispose() {
    _bluetoothIdController.dispose();
    super.dispose();
  }

  Future<void> _updateBluetoothId() async {
    String bluetoothId = _bluetoothIdController.text.trim();
    if (bluetoothId.isNotEmpty) {
      try {
        await FirebaseDatabase.instance.ref()
            .child('students')
            .child(widget.userData['mssv'])
            .update({'bluetoothId': bluetoothId});
        _showMessage('Cập nhật Bluetooth ID thành công!',isSuccess: true);
      } catch (e) {
        _showMessage('Cập nhật Bluetoọth ID thất bại!');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (userRole == "admin") {
      return Scaffold(
        //appBar: AppBar(title: Text("Admin Panel")),
        body: _buildAdminView(),
      );
    } else if (userRole == "sinh viên") {
      return _buildStudentView(); // Trả về Scaffold đã có sẵn trong _buildStudentView()
    } else if (userRole == "giảng viên") {
      return Scaffold(
        //appBar: AppBar(title: Text("Teacher Dashboard")),
        body: _buildTeacherView(),
      );
    }
    return Scaffold(
      body: Center(child: Text("Không xác định vai trò người dùng")),
    );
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
                    image: DecorationImage(
                      image: AssetImage('assets/images/User.jpg'),
                      fit: BoxFit.cover,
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
              // _buildInfoCard("", widget.userData['androidId'] ?? '', "Mã này dùng cho mục đích điểm danh và nhận dạng", isHighlighted: true),
              _buildInfoCard("", widget.userData['deviceId'] ?? '', "Mã này dùng cho mục đích điểm danh và nhận dạng", isHighlighted: true),

              // Ô nhập Bluetooth ID
              const SizedBox(height: 4),
              Align(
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
                        const Text("Bluetooth ID", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 4),
                        Align(
                          alignment: Alignment.center,
                          child: TextField(
                            controller: _bluetoothIdController,
                            textAlign: TextAlign.center, // Căn giữa ngang
                            textAlignVertical: TextAlignVertical.center, // Căn giữa dọc (chỉ hoạt động với maxLines > 1)
                            decoration: InputDecoration(
                              border: OutlineInputBorder(),
                              labelText: "Bluetooth ID hiện tại của bạn",
                              alignLabelWithHint: true, // Để căn giữa labelText nếu có nhiều dòng
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          width: double.infinity, // Chiều rộng bằng màn hình
                          child: ElevatedButton(
                            onPressed: _updateBluetoothId,
                            child: const Text("Lưu"),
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
                        ),
                      ],
                    ),
                  ),
                ),
              ),


            ],
          ),
        ),
      ),
    );
  }

  void _showMessage(String message, {bool isSuccess = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message, style: TextStyle(color: Colors.white)),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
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
                    image: DecorationImage(
                      image: AssetImage('assets/images/User.jpg'),
                      fit: BoxFit.cover,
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
              _buildInfoCard("",widget.userData['mssv'] ?? '', "Tài khoản truy cập cổng thông tin BlueNet"),
              _buildInfoCard("",widget.userData['email'] ?? '', "Email dùng để khôi phục mật khẩu và nhận thông báo"),
              _buildInfoCard("Mã định danh thiết bị", widget.userData['androidId'] ?? '', "Mã này dùng cho mục đích điểm danh và nhận dạng", isHighlighted: true),



            ],
          ),
        ),
      ),
    );
  }
}


