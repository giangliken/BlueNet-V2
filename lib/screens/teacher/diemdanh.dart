import 'dart:async';
import 'package:dio/dio.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:intl/intl.dart';
import '../../config.dart';
import '../../services/BluetoothService.dart';
import '../../services/network.dart';
import 'TaoBuoiDiemDanh.dart';

class Diemdanh extends StatelessWidget {
  final String sessionID;
  final Map<String, dynamic> userData;

  Diemdanh({required this.sessionID, required this.userData});

  @override
  Widget build(BuildContext context) {
    return AttendanceScreen(sessionID: sessionID, userData: userData);
  }
}


class AttendanceScreen extends StatefulWidget {
  final String sessionID;
  final Map<String, dynamic> userData;

  AttendanceScreen({required this.sessionID, required this.userData});

  @override
  _AttendanceScreenState createState() => _AttendanceScreenState();
}


class _AttendanceScreenState extends State<AttendanceScreen> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("attendancesessions");
  final studentRef = FirebaseDatabase.instance.ref("students");

  final BluetoothAttendanceService _bluetoothService = BluetoothAttendanceService();

  Map<String, dynamic> _attendanceData = {};
  int presentCount = 0;
  int absentCount = 0;
  bool _isScanning = false;
  Timer? _timer;
  int _timeLeft = 30;
  bool _isBluetoothOffBannerVisible = false;
  String _searchQuery = '';
  bool _showPresent = true;  // Hiển thị sinh viên có mặt
  bool _showAbsent = false;   // Hiển thị sinh viên vắng mặt


  late StreamSubscription _attendanceSubscription;
  late StreamSubscription<BluetoothAdapterState> _bluetoothSubscription;

  @override
  void initState() {
    super.initState();
    print("session của buổi điểm danh là: ${widget.sessionID}");
    print("Trạng thái quét hiện tại:  $_isScanning");
    _listenToAttendanceChanges();

    _bluetoothSubscription = FlutterBluePlus.adapterState.listen((BluetoothAdapterState state) {
      if (state == BluetoothAdapterState.on) {
        print('Bluetooth đang bật');
        _hideBluetoothOffBanner();
        _listenToAttendanceChanges();
      } else {
        print('Bluetooth đang tắt');
        _showBluetoothOffBanner();
      }
    });

    syncStudentInfoToAttendance(widget.sessionID);
  }

  @override
  void dispose() {
    _attendanceSubscription.cancel();
    _bluetoothSubscription.cancel();
    _timer?.cancel();
    super.dispose();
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

  void syncStudentInfoToAttendance(String sessionId) async {
    final sessionSnapshot = await _dbRef.child(sessionId).get();
    final studentSnapshot = await studentRef.get();

    if (sessionSnapshot.exists && studentSnapshot.exists) {
      final sessionData = Map<String, dynamic>.from(sessionSnapshot.value as Map);
      final studentData = Map<String, dynamic>.from(studentSnapshot.value as Map);

      // Check if the session has a "students" field
      if (sessionData.containsKey('students')) {
        final students = Map<String, dynamic>.from(sessionData['students']);

        for (var studentId in students.keys) {
          final studentInfo = Map<String, dynamic>.from(studentData[studentId]);
          //print("MSSV: ${studentId}");
          print("Lấy dữ liệu thành công!");
        }
      } else {
        print("⚠️ Không tìm thấy dữ liệu 'students' trong session $sessionId.");
      }
    } else {
      print("⚠️ Không tìm thấy dữ liệu cho session $sessionId hoặc danh sách sinh viên.");
    }
  }

  void _listenToAttendanceChanges() {
    _dbRef.onValue.listen((event) {
      if (event.snapshot.exists) {
        final data = event.snapshot.value;

        if (data != null && data is Map) {
          // Lấy session đầu tiên
          final sessionKey = widget.sessionID;
          final sessionData = data[sessionKey];

          if (sessionData is Map && sessionData.containsKey("students")) {
            final students = Map<String, dynamic>.from(sessionData["students"]);
            //print("✅ Dữ liệu students đã được xử lý: $students");

            Map<String, dynamic> updatedData = {};
            int present = 0, absent = 0;

            students.forEach((studentId, details) {
              if (details is Map) {
                updatedData[studentId] = {
                  "studentId": studentId,
                  "studentName": details["studentName"],
                  "status": details["status"],
                  "timeCheckedIn": details["timecheckedin"] ?? "Chưa điểm danh",
                  "bluetoothID": details["bluetoothID"] ?? "Không có",
                  "sessionId": sessionKey, // Đúng session
                };

                if (details["status"] == "Có mặt" || details["status"] == "Đi trễ") {
                  present++;
                } else {
                  absent++;
                }
              }
            });

            setState(() {
              _attendanceData = updatedData;
              presentCount = present;
              absentCount = absent;
            });

            print("🚀 Dữ liệu điểm danh sau khi cập nhật: $_attendanceData");
          } else {
            //print("⚠️ Không tìm thấy dữ liệu students!");
          }
        } else {
          //print("⚠️ Dữ liệu Firebase không hợp lệ: $data");
        }
      }
    });

  }

  //quét thết bị vô hạn định, quét đến khi nào tắt thì thôi
  void _startContinuousScan() async {
    _isScanning = true;
    while (mounted && _isScanning) {
      // Quét các thiết bị Bluetooth
      List<BluetoothDevice> detectedDevices = await _bluetoothService.scanForDevices();
      print("🔍 Thiết bị Bluetooth tìm thấy: ${detectedDevices.map((e) => e.id.toString()).toList()}");

      // Kiểm tra các thiết bị Bluetooth vừa quét và so khớp với danh sách sinh viên
      bool hasUpdated = false;

      for (var device in detectedDevices) {
        String scannedBluetoothID = device.id.toString();
        String deviceName = device.name;
        //print("Device name: $deviceName");
        _attendanceData.forEach((key, entry) {
          if (entry is Map && (entry["bluetoothID"] == scannedBluetoothID || entry['studentId'] == device.name)) {
            // In ra kết quả so sánh mssv và deviceName
            print("So sánh ${device.name} == ${entry['studentId']}");

            String currentStatus = entry["status"] ?? "";

            // Bỏ qua nếu đã "Có mặt" hoặc "Đi trễ"
            if (currentStatus == "Có mặt" || currentStatus == "Đi trễ") {
              print("⏭️ Đã ghi nhận: ${entry['studentName']} (${entry['studentId']}) - $currentStatus");
              return; // bỏ qua nếu đã ghi nhận
            }

            print("🎯 Phát hiện sinh viên: ${entry['studentName']} (${entry['studentId']})");

            // Cập nhật ngay khi quét được thiết bị phù hợp
            // _updateAttendance(entry['sessionId'], entry['studentId'], "Có mặt");
            _updateAttendanceViaApi(
              sessionId: entry['sessionId'],
              mssv: entry['studentId'],
              statusLabel: "Có mặt",
              source: "BLE",
            );
            hasUpdated = true;
          }

        });
      }

      // Nếu không có sinh viên nào được điểm danh, thông báo
      if (!hasUpdated) {
        print("⚠️ Không tìm thấy sinh viên nào trùng với thiết bị Bluetooth.");
        print("Tổng số thiết bị tìm thấy là: ${detectedDevices.length}");
      }

      // Đợi 5 giây trước khi quét lại
      await Future.delayed(Duration(seconds: 5));
    }
  }

  void _stopContinuousScan() {
    _isScanning = false;
    // Có thể thêm log hoặc các thao tác dừng khác nếu cần
    print("🔴 Yêu cầu dừng quét Bluetooth");
  }


  int _scanCount = 0;

// Thay đổi hàm _scanAndMarkAttendance
  void _scanAndMarkAttendance() async {
    _scanCount++;
    setState(() {
      _isScanning = true;
      _timeLeft = _scanCount == 1? 10 : 10; // Đặt thời gian đếm ngược dựa trên số lần nhấn nút
    });

    // Bắt đầu đếm ngược
    _startTimer();

    // Chờ dữ liệu Firebase cập nhật xong trước khi quét
    print("📡 Đang đồng bộ dữ liệu từ Firebase...");
    await Future.delayed(Duration(seconds: 1)); // Đợi Firebase cập nhật
    print("✅ Dữ liệu Firebase đã sẵn sàng");

    // List<BluetoothDevice> detectedDevices = await _bluetoothService.scanForDevices();
    // print("🔍 Thiết bị Bluetooth tìm thấy: ${detectedDevices.map((e) => e.id.toString()).toList()}");

    List<BluetoothDevice> detectedDevices = await _bluetoothService.scanForDevices();
    int totalDevices = detectedDevices.length;

    print("🔍 Tổng cộng ${totalDevices} thiết bị Bluetooth được tìm thấy.");
    print("🔍 Danh sách ID: ${detectedDevices.map((e) => e.id.toString()).toList()}");
    bool hasUpdated = false;

    for (var device in detectedDevices) {
      String scannedBluetoothID = device.id.toString();
      String deviceName = device.name;
      print("Device name: $deviceName");
      _attendanceData.forEach((key, entry) {
        if (entry is Map && (entry["bluetoothID"] == scannedBluetoothID || entry['studentId'] == device.name)) {
          // In ra kết quả so sánh mssv và deviceName
          print("So sánh ${device.name} == ${entry['studentId']}");

          String currentStatus = entry["status"] ?? "";

          // Bỏ qua nếu đã "Có mặt" hoặc "Đi trễ"
          if (currentStatus == "Có mặt" || currentStatus == "Đi trễ") {
            print("⏭️ Đã ghi nhận: ${entry['studentName']} (${entry['studentId']}) - $currentStatus");
            return; // bỏ qua nếu đã ghi nhận
          }

          print("🎯 Phát hiện sinh viên: ${entry['studentName']} (${entry['studentId']})");

          // Cập nhật ngay khi quét được thiết bị phù hợp
          _updateAttendance(entry['sessionId'], entry['studentId'], "Có mặt");

          hasUpdated = true;
        }

      });
    }


    if (!hasUpdated) {
      print("⚠️ Không tìm thấy sinh viên nào trùng với thiết bị Bluetooth.");
    }
  }

  Future<void> _updateAttendanceViaApi({
    required String sessionId,     // numeric string
    required String mssv,          // chính là entry['studentId']
    required String statusLabel,   // "Có mặt" | "Đi trễ" | "Vắng" | "Vắng có phép"
    String source = "BLE",         // hoặc "Manual"
  }) async {
    final token = (widget.userData['accessToken'] ?? '').toString();
    try {
      final res = await dio.post(
        '${AppConfig.apiBaseUrl}/api/diemdanh/capnhattrangthai',
        data: {
          "DiemDanhId": int.parse(sessionId),
          "MSSV": mssv,
          "TrangThaiText": statusLabel,
          "Source": source,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (res.statusCode == 200) {
        // Optimistic update (tùy thích): UI phản xạ ngay trong khi đợi listener Firebase
        setState(() {
          final e = _attendanceData[mssv];
          if (e is Map) {
            e['status'] = statusLabel;
            e['timeCheckedIn'] = ["Có mặt", "Đi trễ"].contains(statusLabel)
                ? DateFormat('HH:mm').format(DateTime.now())
                : "Chưa điểm danh";
          }
        });
        print('✅ API ok – backend đã push Firebase, listener sẽ đồng bộ.');
      } else {
        print('⚠️ API trả mã ${res.statusCode}');
      }
    } on DioException catch (e) {
      print('❌ API error: ${e.message}');
      // Fallback (nếu muốn): đẩy tạm Firebase local để không miss
      // await _updateAttendanceFirebase(sessionId, mssv, statusLabel);
    }
  }


// Hàm đếm ngược
  void _startTimer() {
    const oneSec = Duration(seconds: 1);
    _timer = Timer.periodic(oneSec, (timer) {
      setState(() {
        if (_timeLeft > 0) {
          _timeLeft--;
        } else {
          _finishScanning();
          timer.cancel();
        }
      });
    });
  }

// Hàm kết thúc quét
  void _finishScanning() {
    setState(() {
      _isScanning = false;
    });
  }

  void _updateAttendance(String sessionId, String studentId, String status) {
    final ref = FirebaseDatabase.instance.ref('attendancesessions/$sessionId/students/$studentId');

    ref.update({
      "status": status,
      "timecheckedin": ["Có mặt", "Đi trễ"].contains(status)
          ? DateFormat('HH:mm').format(DateTime.now())
          : "Chưa điểm danh",
    }).then((_) {
      print("✅ Cập nhật điểm danh thành công cho $studentId");
    }).catchError((error) {
      print("❌ Lỗi khi cập nhật điểm danh: $error");
    });
  }



  Widget _buildStatusTag(String label, String currentStatus) {
    Color bgColor;
    switch (label) {
      case "Có mặt":
        bgColor = Colors.green;
        break;
      case "Vắng mặt":
        bgColor = Colors.red;
        break;
      case "Có phép":
        bgColor = Colors.blueGrey;
        break;
      case "Đi trễ":
        bgColor = Colors.orange;
        break;
      default:
        bgColor = Colors.grey;
    }

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: currentStatus == label ? bgColor : Colors.grey.shade300,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: currentStatus == label ? Colors.white : Colors.black,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }



  @override
  Widget build(BuildContext context) {

    final filteredAttendanceData = _attendanceData.values.where((entry) {
      final name = entry['studentName']?.toLowerCase() ?? '';
      final id = entry['studentId']?.toLowerCase() ?? '';
      final status = entry['status'] ?? '';

      bool matchesSearch = name.contains(_searchQuery.toLowerCase()) || id.contains(_searchQuery.toLowerCase());

      // Kiểm tra checkbox lọc trạng thái
      bool matchesStatus = false;
      if (_showPresent && (status == "Có mặt" || status == "Đi trễ")) {
        matchesStatus = true;
      }
      if (_showAbsent && (status == "Vắng mặt" || status == "Có phép" || status == "Chưa điểm danh")) {
        matchesStatus = true;
      }

      return matchesSearch && matchesStatus;
    }).toList()
      ..sort((a, b) {
        final aName = a['studentName']?.toLowerCase() ?? '';
        final bName = b['studentName']?.toLowerCase() ?? '';

        final aLastName = aName.split(' ').last;
        final bLastName = bName.split(' ').last;

        return aLastName.compareTo(bLastName); // sắp theo tên cuối
      });



    return Scaffold(
      //appBar: AppBar(title: Text("Điểm danh sinh viên")),
      appBar: AppBar(
        title: Text("Điểm danh sinh viên"),
        backgroundColor: Colors.white,
        leading: IconButton(
          icon: Icon(Icons.arrow_back),
          onPressed: () {
            Navigator.pop(context);
          },
        ),
      ),
      backgroundColor: Colors.white,
      body: Column(
        children: [
          if (!_isBluetoothOffBannerVisible)
          Row(
          mainAxisAlignment: MainAxisAlignment.center,
            children: [
              //Spacer(),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: ElevatedButton(
                  onPressed: () {
                    showDialog(
                      context: context,
                      builder: (BuildContext context) {
                        return Dialog(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(20),
                          ),
                          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24), // 🎯 Cách mép
                          child: Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(20), // 🎯 Phải giống như trong Dialog
                            ),

                            child: StatefulBuilder(
                              builder: (context, setStateDialog) {
                                return Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    SwitchListTile(
                                      tileColor: Colors.white,
                                      title: const Text(
                                        'Bật quét Bluetooth',
                                        style: TextStyle(color: Colors.black),
                                      ),
                                      value: _isScanning,
                                      onChanged: (bool value) {
                                        setStateDialog(() {
                                          _isScanning = value;
                                          if (value) {
                                            _startContinuousScan();
                                          } else {
                                            _stopContinuousScan();
                                          }
                                        });
                                      },


                                    ),
                                    const SizedBox(height: 8),
                                    Center(
                                      child: ElevatedButton(
                                        onPressed: () {
                                          Navigator.of(context).pop();
                                        },
                                        style: ElevatedButton.styleFrom(
                                          backgroundColor: Colors.black,
                                          shape: RoundedRectangleBorder(
                                            borderRadius: BorderRadius.circular(20),
                                          ),
                                        ),
                                        child: const Text('Đóng', style: TextStyle(color: Colors.white)),
                                      ),
                                    ),
                                  ],
                                );
                              },
                            ),
                          ),

                        );
                      },
                    );
                  },
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.power_settings_new, color: Colors.white),
                      SizedBox(width: 5),
                      Text(
                        "Bật/Tắt quét Bluetooth",
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.black,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                ),
              ),


            ],
          ),

          // Banner khi Bluetooth tắt
          if (_isBluetoothOffBannerVisible)
            Positioned(
              top: 0,
              left: 0,
              right: 0,
              child: Container(
                  color: Colors.orange, // Màu nền cam
                  padding: EdgeInsets.all(10),
                  width: MediaQuery.of(context).size.width, // Chiều rộng toàn màn hình
                  //height: 60, // Chiều cao của banner
                  child: Center(
                    child: Text(
                      'Chưa bật Bluetooth',
                      style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                  )
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              style: TextStyle(fontSize: 16),
              decoration: InputDecoration(
                hintText: 'Tìm sinh viên theo tên hoặc mã số',
                prefixIcon: Icon(Icons.search, size: 18),
                contentPadding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
              ),
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.all(8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  children: [
                    Checkbox(
                      value: _showPresent,
                      onChanged: (val) {
                        setState(() {
                          _showPresent = val ?? true;
                        });
                      },
                    ),
                    Text("Có mặt"),
                  ],
                ),
                SizedBox(width: 100),
                Row(
                  children: [
                    Checkbox(
                      value: _showAbsent,
                      onChanged: (val) {
                        setState(() {
                          _showAbsent = val ?? true;
                        });
                      },
                    ),
                    Text("Vắng"),
                  ],
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Text("Có mặt: $presentCount", style: TextStyle(fontSize: 18, color: Colors.green)),
                Text("Vắng mặt: $absentCount", style: TextStyle(fontSize: 18, color: Colors.red)),
              ],
            ),
          ),

          // _isScanning
          //     ? Center(
          //   child: Column(
          //     children: [
          //       CircularProgressIndicator(),
          //       Text("Đang điểm danh... ($_timeLeft s)"),
          //     ],
          //   ),
          // )
          //     : ElevatedButton(
          //   onPressed: _isBluetoothOffBannerVisible ? null : _scanAndMarkAttendance, // Vô hiệu hóa nút khi Bluetooth tắt
          //   child: Text("Điểm danh qua Bluetooth"),
          //   style: ElevatedButton.styleFrom(
          //     backgroundColor: _isBluetoothOffBannerVisible ? Colors.grey : Colors.white, // Màu nút khi bị vô hiệu hóa
          //     foregroundColor: Colors.black,
          //   ),
          // ),
          SizedBox(height: 10,),
          Expanded(
            child: _attendanceData.isEmpty
                ? Center(child: Text("Không có dữ liệu điểm danh"))
                : ListView.builder(
              itemCount: filteredAttendanceData.length,
              itemBuilder: (context, index) {
                var entry = filteredAttendanceData[index];
                // // In thông tin điểm danh ra console
                // print("Sinh viên: ${entry['studentName']} (${entry['studentId']})");
                // print("Giờ vào lớp: ${entry['timeCheckedIn']}");
                // print("Trạng thái: ${entry['status']}");
                // print("--------------------------");
                //bool isPresent = entry['status'] == "Có mặt";
                Color _getStatusColor(String status) {
                  switch (status) {
                    case 'Có mặt':
                      return Colors.green;
                    case 'Vắng mặt':
                      return Colors.red;
                    case 'Có phép':
                      return Colors.orange;
                    case 'Đi trễ':
                      return Colors.blue;
                    default:
                      return Colors.grey;
                  }
                }



                return Card(
                  shape: RoundedRectangleBorder(
                    side: BorderSide(color: Colors.black, width: 1), // Viền đen
                    borderRadius: BorderRadius.circular(8), // Bo góc
                  ),
                  color: Colors.white, // Màu nền
                  child: Column(
                    children: [
                      ListTile(
                        title: Text("${entry['studentName']}\n(${entry['studentId']})"),
                        subtitle: Text("Giờ vào lớp: ${entry['timeCheckedIn']}"),
                        leading: Icon(Icons.person,
                            color: entry['status'] == "Có mặt"
                                ? Colors.green
                                : entry['status'] == "Đi trễ"
                                ? Colors.orange
                                : Colors.red),
                        trailing: entry['status'] == "Có mặt" || entry['status'] == "Đi trễ"
                            ? Icon(Icons.check_circle,
                            color: entry['status'] == "Đi trễ"
                                ? Colors.orange
                                : Colors.green)
                            : null,
                      ),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                          children: [
                            GestureDetector(
                              onTap: () {
                                _updateAttendanceViaApi(
                                  sessionId: entry['sessionId'],
                                  mssv: entry['studentId'],
                                  statusLabel: "Có mặt",
                                  source: "Manual",
                                );
                              },
                              child: _buildStatusTag("Có mặt", entry['status']),
                            ),
                            GestureDetector(
                              onTap: () {
                                _updateAttendanceViaApi(
                                  sessionId: entry['sessionId'],
                                  mssv: entry['studentId'],
                                  statusLabel: "Đi trễ",
                                  source: "Manual",
                                );
                              },
                              child: _buildStatusTag("Đi trễ", entry['status']),
                            ),
                            GestureDetector(
                              onTap: () {
                                _updateAttendanceViaApi(
                                  sessionId: entry['sessionId'],
                                  mssv: entry['studentId'],
                                  statusLabel: "Vắng mặt",
                                  source: "Manual",
                                );
                              },
                              child: _buildStatusTag("Vắng mặt", entry['status']),
                            ),
                            GestureDetector(
                              onTap: () {
                                _updateAttendanceViaApi(
                                  sessionId: entry['sessionId'],
                                  mssv: entry['studentId'],
                                  statusLabel: "Có phép",
                                  source: "Manual",
                                );
                              },
                              child: _buildStatusTag("Có phép", entry['status']),
                            ),

                            // GestureDetector(
                            //   onTap: () {
                            //     _updateAttendance(entry['sessionId'], entry['studentId'], "Đi trễ");
                            //   },
                            //   child: _buildStatusTag("Đi trễ", entry['status']),
                            // ),
                            // GestureDetector(
                            //   onTap: () {
                            //     _updateAttendance(entry['sessionId'], entry['studentId'], "Vắng");
                            //   },
                            //   child: _buildStatusTag("Vắng", entry['status']),
                            // ),
                            // GestureDetector(
                            //   onTap: () {
                            //     _updateAttendance(entry['sessionId'], entry['studentId'], "Vắng có phép");
                            //   },
                            //   child: _buildStatusTag("Vắng có phép", entry['status']),
                            // ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );

              },
            ),
          ),
        ],
      ),
    );
  }
}
