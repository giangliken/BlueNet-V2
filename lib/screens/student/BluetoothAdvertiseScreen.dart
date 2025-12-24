import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'AttendanceSuccessScreen.dart';

class BluetoothAdvertiseScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String? faceTicketId;
  const BluetoothAdvertiseScreen({Key? key, required this.userData,this.faceTicketId}) : super(key: key);

  @override
  State<BluetoothAdvertiseScreen> createState() => _BluetoothAdvertiseScreenState();
}

class _BluetoothAdvertiseScreenState extends State<BluetoothAdvertiseScreen> {
  static const platform = MethodChannel('com.towkteam.bluetooth');
  bool isAdvertising = false;
  late DatabaseReference attenRef;

  @override
  void initState() {
    super.initState();
    attenRef = FirebaseDatabase.instance.ref("attendancesessions");
    _advertiseDeviceName(widget.userData["mssv"].toString());
    _listenStatusChange(widget.userData['mssv']);
  }

  //Hàm quảng bá BLE
  Future<void> _advertiseDeviceName(String deviceName) async {
    try {
      final bool result = await platform.invokeMethod('advertiseDeviceName', {'deviceName': deviceName});
      print('Kết quả quảng bá: $result');
      setState(() {
        isAdvertising = result;
      });
    } on PlatformException catch (e) {
      print("Lỗi quảng bá: ${e.message}");
      setState(() {
        isAdvertising = false;
      });
    }
  }

  //Hàm lắng nghe sự thay đổi
  void _listenStatusChange(String mssv) {
    attenRef.onChildChanged.listen((DatabaseEvent event) async {
      final String? changedNodeKey = event.snapshot.key;

      if (event.snapshot.exists) {
        final session = Map<String, dynamic>.from(event.snapshot.value as Map);

        if (session.containsKey("students")) {
          final students = Map<String, dynamic>.from(session["students"]);

          if (students.containsKey(mssv)) {
            final studentData = Map<String, dynamic>.from(students[mssv]);
            final newStatus = studentData["status"]?.toString() ?? "";

            if (newStatus == "Có mặt" || newStatus == "Đi trễ") {
              if (changedNodeKey != null && context.mounted) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => AttendanceSuccessScreen(message: "Điểm danh thành công!" ?? '',userData: widget.userData,),
                  ),
                );
              }
            }
          }
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Điểm danh'), backgroundColor: Colors.white),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(20.0),
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Image.asset(
                    isAdvertising
                        ? 'assets/images/output-onlinegiftools.gif'
                        : 'assets/images/Settings Warning Error.gif',
                    width: 400,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAdvertising
                        ? 'Đang phát tín hiệu điểm danh'
                        : 'Không thể phát tín hiệu',
                    style: const TextStyle(fontSize: 16, color: Colors.black),
                  ),
                ],
              ),
            ),
          ),
          Positioned(
            bottom: 10,
            right: 10,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                const Text(
                  "status: ",
                  style: TextStyle(fontSize: 13,fontStyle: FontStyle.italic, color: Colors.grey),
                ),
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: isAdvertising ? Colors.green : Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
