import 'package:audioplayers/audioplayers.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';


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
  bool _isBluetoothOffBannerVisible = false;


  @override
  void initState() {
    super.initState();
    attenRef = FirebaseDatabase.instance.ref("attendancesessions");
    _advertiseDeviceName(widget.userData["mssv"].toString());
    _listenStatusChange(widget.userData['mssv']);
  }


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

  // Future<List<LopHocSinhVien>> fetchDanhSachLopHoc(String mssv) async {
  //   final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc");
  //   final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects");
  //
  //   final snapshot = await lopHocRef.get();
  //   final data = (snapshot.value as Map<Object?, Object?>?)?.cast<String, dynamic>();
  //
  //   List<LopHocSinhVien> danhSachLop = [];
  //
  //   if (data != null) {
  //     for (var entry in data.entries) {
  //       final lopHocKey = entry.key; // "SPACE040701"
  //       print("Mã lớp học (Firebase Key): $lopHocKey");
  //       final value = Map<String, dynamic>.from(entry.value);
  //       final studentMap = value["danh_sach_sinh_vien"];
  //       final studentList = studentMap is Map ? studentMap.keys.map((e) => e.toString()).toList() : [];
  //       final namHoc = value["nam_hoc"]?.toString() ?? "";
  //
  //       if (namHoc != "2025") continue;
  //       if (!studentList.contains(mssv)) continue;
  //
  //       final classID = value["classid"]?.toString() ?? "";
  //       final subjectID = value["subjectid"]?.toString() ?? "";
  //       final hocKy = value["hoc_ky"]?.toString() ?? "";
  //
  //       String subjectName = subjectID;
  //       int? credits;
  //
  //       final subjectSnapshot = await subjectRef.child(subjectID).get();
  //       if (subjectSnapshot.exists && subjectSnapshot.value != null) {
  //         final subjectData = Map<String, dynamic>.from(subjectSnapshot.value as Map);
  //         subjectName = subjectData["subjectname"]?.toString() ?? subjectID;
  //         credits = subjectData["credits"] is int
  //             ? subjectData["credits"]
  //             : int.tryParse(subjectData["credits"]?.toString() ?? '');
  //       }
  //       print("Năm học: $namHoc");
  //       print("Mã lớp: $classID");
  //       print("Tên môn: $subjectName");
  //       print("Học kỳ $hocKy");
  //
  //       LopHocSinhVien lop = LopHocSinhVien(
  //         subjectID: subjectID,
  //         subjectName: subjectName,
  //         room: "", // Không cần room ở đây
  //         thu: 0,
  //         startTime: "",
  //         endTime: "",
  //         classID: classID,
  //         date: "",
  //         credits: credits,
  //         teacherName: "",
  //         semester: hocKy,
  //         lopHocKey: lopHocKey,
  //       );
  //
  //       danhSachLop.add(lop);
  //     }
  //   }
  //
  //   return danhSachLop;
  // }

  Future<void> fetchLopHocId(String sessionKey, String mssv) async {
    final DatabaseReference sessionRef = FirebaseDatabase.instance.ref("attendancesessions/$sessionKey/lop_hoc_id");

    final DataSnapshot snapshot = await sessionRef.get();

    if (snapshot.exists) {
      final lopHocId = snapshot.value.toString();
      print("Lớp học ID: $lopHocId");

      // Lấy subjectName từ lopHocId
      final subjectName = await getSubjectNameFromLopHoc(lopHocId);

      // Navigator.pushReplacement(
      //   context,
      //   MaterialPageRoute(
      //     builder: (_) => LichSuDiemDanhScreen(
      //       mssv: mssv,
      //       subjectName: subjectName,
      //       lopHocKey: lopHocId,
      //     ),
      //   ),
      // );

    } else {
      print("Không tìm thấy node lop_hoc_id");
    }
  }


  Future<String> getSubjectNameFromLopHoc(String lopHocId) async {
    final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc/$lopHocId");
    final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects");

    final lopHocSnapshot = await lopHocRef.get();
    if (!lopHocSnapshot.exists) return "";

    final lopHocData = Map<String, dynamic>.from(lopHocSnapshot.value as Map);
    final subjectId = lopHocData["subjectid"]?.toString() ?? "";

    if (subjectId.isEmpty) return "";

    final subjectSnapshot = await subjectRef.child(subjectId).get();
    if (!subjectSnapshot.exists) return "";

    final subjectData = Map<String, dynamic>.from(subjectSnapshot.value as Map);
    return subjectData["subjectname"]?.toString() ?? "";
  }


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

            if (newStatus == "Có mặt") {
              // Hiển thị dialog trước, sau đó mới chuyển trang
              if (changedNodeKey != null && context.mounted) {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: const Text("Điểm danh"),
                    content: const Text("Bạn đã điểm danh thành công!"),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.of(context).pop(); // đóng dialog
                          fetchLopHocId(changedNodeKey, widget.userData['mssv']); // sau đó gọi
                        },
                        child: const Text("OK"),
                      ),
                    ],
                  ),
                );
              }
            }
          }
        }
      }
    });
  }



  void _showBluetoothOffBanner() {
    if (!_isBluetoothOffBannerVisible) {
      setState(() {
        _isBluetoothOffBannerVisible = true;
      });
    }
  }

  void _hideBluetoothOffBanner() {
    if (_isBluetoothOffBannerVisible) {
      setState(() {
        _isBluetoothOffBannerVisible = false;
      });
    }
  }

  void _showSnackbar(String message) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 3),
          ),
        );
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
                  width: 10,  // Đường kính của hình tròn
                  height: 10,
                  decoration: BoxDecoration(
                    color: isAdvertising ? Colors.green : Colors.red,  // Xanh nếu quảng bá, đỏ nếu không
                    shape: BoxShape.circle,  // Hình tròn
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

class LopHocSinhVien {
}
