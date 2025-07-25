import 'dart:io';

import 'package:bluenet/screens/student/BluetoothAdvertiseScreen.dart';
import 'package:bluenet/screens/teacher/BluetoothScan.dart';
import 'package:bluenet/screens/teacher/diemdanh.dart';
import 'package:excel/excel.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';

class DanhSachBuoiDiemDanh extends StatefulWidget {
  final String ID;
  final String ClassID;

  const DanhSachBuoiDiemDanh({Key? key, required this.ID, required this.ClassID}) : super(key: key);

  @override
  _DanhSachBuoiDiemDanhState createState() => _DanhSachBuoiDiemDanhState();
}

class _DanhSachBuoiDiemDanhState extends State<DanhSachBuoiDiemDanh> {

  Future<List<Map<String, dynamic>>> fetchBuoiDiemDanh(String classID) async {
    final DatabaseReference ref = FirebaseDatabase.instance.ref("attendancesessions");
    final snapshot = await ref.get();

    if (!snapshot.exists) return []; // Nếu không có dữ liệu thì trả về danh sách rỗng.

    final data = Map<String, dynamic>.from(snapshot.value as Map);

    List<Map<String, dynamic>> sessions = [];

    data.forEach((key, value) {
      if (value is Map) {
        final session = Map<String, dynamic>.from(value);
        final lopId = session["lop_hoc_id"];
        final ngay = session["ngaytao"];
        final trangthai = session["status"];
        final buoi = session["buoi"];

        if (lopId == classID) {
          sessions.add({
            "id": key,
            "ngaytao": ngay ?? "Không rõ", // Nếu không có ngày kích hoạt thì mặc định là "Không rõ"
            "status": trangthai ?? "Không rõ", // Nếu không có trạng thái thì mặc định là "Không rõ"
            "buoi": buoi ?? "Không rõ",
          });
        }
      }
    });

    sessions.sort((a, b) {
      int aBuoi = int.tryParse(a["buoi"].toString()) ?? 0;
      int bBuoi = int.tryParse(b["buoi"].toString()) ?? 0;
      return aBuoi.compareTo(bBuoi);
    });

    return sessions; // Trả về danh sách các buổi điểm danh
  }

  Future<void> _addNewSession(BuildContext context, String buoi) async {
    final ref = FirebaseDatabase.instance.ref("attendancesessions");
    final classRef = FirebaseDatabase.instance.ref("classsess/${widget.ID}");
    final formattedDateTime = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());

    final newRef = ref.push();
    await newRef.set({
      "buoi": buoi,
      "lop_hoc_id": widget.ID,
      "ma_lop": widget.ClassID,
      "ngaytao": formattedDateTime,
      "status": "Chưa kích hoạt",
    });
  }

  Future<Map<String, dynamic>> fetchStudentsForClass(String classID) async {
    final ref = FirebaseDatabase.instance.ref('classes');
    final snapshot = await ref.child(classID).get();

    if (!snapshot.exists) {
      print("Không có lớp học này.");
      return {};
    }

    final classData = Map<String, dynamic>.from(snapshot.value as Map);

    // Lấy danh sách sinh viên từ lớp học
    if (classData.containsKey('students')) {
      final students = Map<String, dynamic>.from(classData['students']);
      return students;
    } else {
      print("Không có sinh viên trong lớp này.");
      return {};
    }
  }

  Future<void> addStudentsToSession(String sessionID, String classID) async {
    final students = await fetchStudentsForClass(classID); // Map<String, bool>

    // Kiểm tra nếu không có sinh viên trong lớp
    if (students.isEmpty) {
      print('Không có sinh viên trong lớp này.');
      return;
    }

    final sessionRef = FirebaseDatabase.instance.ref('attendancesessions/$sessionID/students');

    final Map<String, dynamic> studentsToAdd = {};

    for (final entry in students.entries) {
      final studentID = entry.key;
      final hasJoined = entry.value;

      final studentRef = FirebaseDatabase.instance.ref('students/$studentID');
      final studentSnapshot = await studentRef.get();

      if (studentSnapshot.exists) {
        final studentData = Map<String, dynamic>.from(studentSnapshot.value as Map);
        final studentName = ((studentData['hoSv'] ?? '') + ' ' + (studentData['tenSv'] ?? '')).trim();
        final bluetoothID = studentData['bluetoothId'] ?? 'Không xác định';

        final studentInfo = {
          "bluetoothID": bluetoothID,
          "status": "Chưa điểm danh",
          "studentID": int.tryParse(studentID) ?? studentID,
          "studentName": studentName,
          "timecheckedin": "Chưa điểm danh",
        };

        studentsToAdd[studentID] = studentInfo;

        print('MSSV: $studentID, Tên: $studentName, bluetoothID: $bluetoothID, Đã tham gia: $hasJoined');
      } else {
        print('Không tìm thấy thông tin sinh viên với MSSV: $studentID');
      }
    }

    await sessionRef.update(studentsToAdd);

    print("✅ Đã thêm ${studentsToAdd.length} sinh viên vào buổi điểm danh $sessionID");
  }

  // Hàm lấy thời gian hiện tại dạng HH:mm
  String getCurrentTime() {
    final now = DateTime.now();
    return "${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}";
  }

  Future<void> _showMessage(BuildContext context, String message, {bool isSuccess = false}) async {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isSuccess ? Colors.green : Colors.red,
      ),
    );

    // Sau khi thông báo thành công, làm mới lại dữ liệu
    if (isSuccess) {
      setState(() {
        // Chỉ cần gọi setState() để làm mới giao diện
        // fetch lại dữ liệu của buổi điểm danh
      });
    }
  }


  void testExcelSheetOperations(Excel excel) {
    // Lấy sheet hoặc tạo mới nếu chưa có
    Sheet sheetObject = excel['SheetName'];

    // Lấy cell A1
    var cell = sheetObject.cell(CellIndex.indexByString('A1'));

    // Thử đặt giá trị các kiểu khác nhau cho cell
    cell.value = null; // Xóa giá trị cũ
    cell.value = TextCellValue('Some Text');
    cell.value = IntCellValue(8);
    cell.value = BoolCellValue(true);
    cell.value = DoubleCellValue(13.37);
    cell.value = DateCellValue(year: 2023, month: 4, day: 20);
    cell.value = TimeCellValue(hour: 20, minute: 15, second: 5, millisecond: 0);
    cell.value = DateTimeCellValue(year: 2023, month: 4, day: 20, hour: 15, minute: 30);

    // In ra loại giá trị của cell
    print('CellType: ' + (switch (cell.value) {
      null => 'empty cell',
      TextCellValue() => 'text',
      FormulaCellValue() => 'formula',
      IntCellValue() => 'int',
      BoolCellValue() => 'bool',
      DoubleCellValue() => 'double',
      DateCellValue() => 'date',
      TimeCellValue() => 'time',
      DateTimeCellValue() => 'date with time',
      _ => 'unknown',
    }));

  }


  Future<String> saveExcelFile(Excel excel) async {
    final directory = await getApplicationDocumentsDirectory(); // hoặc getExternalStorageDirectory()
    final path = directory.path;
    final fileBytes = excel.save();

    final file = File('$path/my_excel_file.xlsx');
    await file.writeAsBytes(fileBytes!);

    return file.path;  // trả về đường dẫn file vừa lưu
  }

  @override
  Widget build(BuildContext context) {
    //String malop = widget.ClassID;
    //print("ID lớp học là: $malop");

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Danh sách buổi điểm danh', style: TextStyle(fontWeight: FontWeight.bold)),
        actions: [
          IconButton(
            icon: Icon(Icons.file_download, color: Colors.green),
            tooltip: 'Xuất Excel',
            onPressed: () async {

            },
          ),
        ],
      ),

      backgroundColor: Colors.white,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchBuoiDiemDanh(widget.ID),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('Không có buổi điểm danh nào'),
                  SizedBox(height: 20),
                ],
              ),
            );
          }

          final List<Map<String, dynamic>> data = snapshot.data!;
          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (context, index) {
              final sessionData = data[index];
              return ListTile(
                title: Text('Buổi: ${sessionData["buoi"]}', style: TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Trạng thái: ${sessionData["status"]}'),
                    Text('Ngày tạo: ${sessionData["ngaytao"]}'),
                  ],
                ),
                onTap: () async {
                  final sessionID = sessionData["id"];
                  final status = sessionData["status"]; // Lấy trạng thái hiện tại của buổi điểm danh
                  if (status == "Chưa kích hoạt") {
                    showDialog(
                      context: context,
                      barrierDismissible: false,
                      builder: (BuildContext context) {
                        return Dialog(
                          backgroundColor: Colors.transparent,
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Image.asset('assets/images/loading.gif', width: 100),
                              const SizedBox(height: 16),
                              const Text("Đang khởi tạo...", style: TextStyle(color: Colors.white)),
                            ],
                          ),
                        );
                      },
                    );

                    try {
                      await FirebaseDatabase.instance.ref('attendancesessions/$sessionID').update({
                        "status": "Đã kích hoạt",
                      });

                      await addStudentsToSession(sessionID, widget.ClassID);

                      Navigator.of(context).pop();

                      showDialog(
                        context: context,
                        barrierDismissible: false,
                        builder: (BuildContext context) {
                          return Dialog(
                            backgroundColor: Colors.transparent,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Image.asset('assets/images/success.gif', width: 100),
                                const SizedBox(height: 16),
                                const Text("Khởi tạo thành công!", style: TextStyle(color: Colors.white)),
                              ],
                            ),
                          );
                        },
                      );

                      await Future.delayed(Duration(seconds: 3));
                      Navigator.of(context).pop();

                      _showMessage(context, "Khởi tạo thành công!. Bấm lần nữa để điểm danh!", isSuccess: true);
                    } catch (e) {
                      Navigator.of(context).pop();
                      _showMessage(context, "Lỗi khi thêm sinh viên: $e", isSuccess: false);
                    }
                  } else if(status == "Đã kích hoạt"){
                    //print("Là vâậy đó $sessionID");
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => Diemdanh(sessionID: sessionID,)), // Chuyển đến trang Thời khóa biểu
                    );
                  }
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final sessions = await fetchBuoiDiemDanh(widget.ID);

          List<int> existingBuoiNumbers = sessions
              .map((session) => int.tryParse(session["buoi"].toString()) ?? 0)
              .toList();

          int nextBuoi = existingBuoiNumbers.isEmpty
              ? 1
              : (existingBuoiNumbers.reduce((a, b) => a > b ? a : b) + 1);

          await _addNewSession(context, nextBuoi.toString());

          (context as Element).reassemble();
        },
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
        child: Icon(Icons.add),
      ),
    );
  }
}
