import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:intl/intl.dart';

class CreateAttendanceSessionPage extends StatefulWidget {
  @override
  _CreateAttendanceSessionPageState createState() => _CreateAttendanceSessionPageState();
}

class _CreateAttendanceSessionPageState extends State<CreateAttendanceSessionPage> {
  final DatabaseReference _attendanceRef = FirebaseDatabase.instance.ref("attendancesessions");
  final DatabaseReference _studentRef = FirebaseDatabase.instance.ref("students");

  String? selectedClass;
  List<String> classList = [];

  @override
  void initState() {
    super.initState();
    loadClasses();
  }

  void loadClasses() async {
    final snapshot = await _studentRef.get();
    if (snapshot.exists) {
      Map<dynamic, dynamic> students = snapshot.value as Map<dynamic, dynamic>;

      Set<String> classes = {}; // dùng Set để không trùng
      students.forEach((key, value) {
        if (value['classID'] != null) {
          classes.add(value['classID']);
        }
      });

      setState(() {
        classList = classes.toList();
      });
    }
  }

  void createAttendanceSession() async {
    if (selectedClass == null) return;

    final studentsSnapshot = await _studentRef.orderByChild('classID').equalTo(selectedClass).get();
    if (!studentsSnapshot.exists) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Không tìm thấy sinh viên trong lớp này')),
      );
      return;
    }

    Map<dynamic, dynamic> students = studentsSnapshot.value as Map<dynamic, dynamic>;

    String today = DateFormat('yyyyMMdd').format(DateTime.now());
    String sessionID = "Session_${today}_$selectedClass";

    Map<String, dynamic> sessionData = {};

    students.forEach((key, value) {
      sessionData[key.toString()] = {
        "bluetoothID": "",
        "status": "Vắng",
        "studentID": value['studentID'],
        "studentName": value['studentName'],
        "timecheckedin": "Chưa điểm danh",
      };
    });

    sessionData["classID"] = selectedClass;
    sessionData["status"] = "Đã kích hoạt";

    await _attendanceRef.child(sessionID).set(sessionData);

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Tạo buổi điểm danh thành công!')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Tạo Buổi Điểm Danh')),
      body: Padding(
        padding: const EdgeInsets.all(20.0),
        child: Column(
          children: [
            DropdownButton<String>(
              hint: Text('Chọn lớp học'),
              value: selectedClass,
              items: classList.map((classID) {
                return DropdownMenuItem(
                  value: classID,
                  child: Text(classID),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  selectedClass = value;
                });
              },
            ),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: createAttendanceSession,
              child: Text('Tạo buổi điểm danh'),
            ),
          ],
        ),
      ),
    );
  }
}
