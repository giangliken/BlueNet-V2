import 'package:bluenet/screens/teacher/DanhSachBuoiDiemDanh.dart';
import 'package:bluenet/screens/teacher/diemdanh.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:flutter_svg/svg.dart';

import '../../models/LopHocModel.dart';

class HienThiLopGiangDay extends StatelessWidget {
  final Map<String, dynamic> userData;
  const HienThiLopGiangDay({Key? key, required this.userData}) : super(key: key);


  Future<List<Map<String, dynamic>>> fetchLopGiangDay(String magv) async {
    final DatabaseReference lopRef = FirebaseDatabase.instance.ref("lop_hoc");
    final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects");

    final lopSnapshot = await lopRef.get();
    final subjectSnapshot = await subjectRef.get();

    if (!lopSnapshot.exists) return [];

    Map<String, dynamic> lopData = Map<String, dynamic>.from(lopSnapshot.value as Map);
    Map<String, dynamic> subjectData = subjectSnapshot.exists
        ? Map<String, dynamic>.from(subjectSnapshot.value as Map)
        : {};

    List<Map<String, dynamic>> result = [];

    lopData.forEach((sessionId, value) {
      Map<String, dynamic> lop = Map<String, dynamic>.from(value);

      // Kiểm tra giảng viên phụ trách lớp (session) có trùng với magv không
      if (magv == lop["giang_vien_phu_trach"].toString()) {
        String subjectId = lop["subjectid"] ?? "";
        String subjectName = subjectData[subjectId]?["subjectname"] ?? "Không rõ tên môn";

        lop["subjectName"] = subjectName;
        lop["sessionId"] = sessionId;  // Lưu sessionId vào lớp học
        lop["classId"] = sessionId;  // Lưu lại khóa cha là classId

        result.add(lop);
      }
    });

    return result;
  }





  @override
  Widget build(BuildContext context) {
    String magv = userData['mssv'] ?? '';
    print("MSSV hoặc mã giảng viên: $magv");
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text('Danh sách lớp điểm danh',style: TextStyle(fontWeight: FontWeight.bold),),
      ),
      backgroundColor: Colors.white,
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: fetchLopGiangDay(userData['mssv']),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(child: Text('Lỗi: ${snapshot.error}'));
          }

          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return Center(child: Text('Không có lớp nào'));
          }

          final List<Map<String, dynamic>> data = snapshot.data!;

          return ListView.builder(
            itemCount: data.length,
            itemBuilder: (context, index) {
              final sessionData = data[index];
              return ListTile(
                leading: Icon(Icons.book, color: Colors.black),
                title: Text('Môn : ${sessionData["subjectName"]}',style: TextStyle(fontWeight: FontWeight.bold),),
                subtitle: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    //Text('Trạng thái lớp: ${sessionData["status"] ?? "Chưa rõ"}'),
                    Text('Mã lớp: ${sessionData["classid"] ?? "Chưa rõ"}'),
                    Text('Học kỳ: ${sessionData["hoc_ky"]} | Năm học ${sessionData["nam_hoc"]}'),
                  ],
                ),

                onTap: () {

                  // Lấy sessionID và in ra màn hình (console)
                  String sessionId = sessionData["sessionId"]?.toString() ?? "Không có sessionid";
                  String classId = sessionData["classid"]?.toString() ?? "Không có classid"; // <- Lấy classid
                  //
                  // print("Session ID: $sessionId");
                  // print("Class ID: $classId"); // <- In ra classid

                  //Chuyển sang màn hình DanhSachBuoiDiemDanh và truyền sessionId
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => DanhSachBuoiDiemDanh(ID: sessionId, ClassID: classId),
                    ),
                  );
                },


              );
            },
          );
        },
      ),

    );
  }
}

