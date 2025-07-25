import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import '../../models/LopHocSinhVienModel.dart';


class TKBTab extends StatelessWidget {
  final Map<String, dynamic> userData;

  const TKBTab({Key? key, required this.userData}) : super(key: key);

  Future<Map<String, List<LopHocSinhVien>>> fetchTKBTab(String mssv) async {
    final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc");
    final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects");

    final snapshot = await lopHocRef.get();


    final data = (snapshot.value as Map<Object?, Object?>?)?.cast<String, dynamic>();

    Map<String, List<LopHocSinhVien>> groupedLopHocSinhVien = {};

    if (data != null) {
      for (var entry in data.entries) {
        final lopHocKey = entry.key; // "SPACE040701"
        final value = Map<String, dynamic>.from(entry.value);

        final studentMap = value["danh_sach_sinh_vien"];
        final studentList = studentMap is Map
            ? studentMap.keys.map((e) => e.toString()).toList()
            : [];
        final namHoc = value["nam_hoc"]?.toString() ?? "";

        // Lọc lớp học theo năm học (ví dụ: chỉ lấy lớp học trong năm học 2025)
        if (namHoc != "2025") continue; // Nếu không phải năm học 2025 thì bỏ qua lớp này

        if (studentList == null || !studentList.contains(mssv)) {
          continue;  // Nếu danh sách null hoặc không chứa mssv, bỏ qua
        }

        final classID = value["classid"]?.toString() ?? "";
        final subjectID = value["subjectid"]?.toString() ?? "";
        final giangVien = value["giang_vien_phu_trach"]?.toString() ?? "";
        final hocKy = value["hoc_ky"]?.toString() ?? "";

        final lich = value["lich_hoc"] != null ? Map<String, dynamic>.from(value["lich_hoc"]) : null;
        final thu = lich?["thu"] as int?;
        final phongHoc = lich?["phong_hoc"]?.toString() ?? "";
        final gioBatDau = lich?["gio_bat_dau"]?.toString() ?? "";
        final gioKetThuc = lich?["gio_ket_thuc"]?.toString() ?? "";

        String subjectName = subjectID;
        int? credits;

        final subjectSnapshot = await subjectRef.child(subjectID).get();
        if (subjectSnapshot.exists && subjectSnapshot.value != null) {
          final subjectData = Map<String, dynamic>.from(subjectSnapshot.value as Map);
          subjectName = subjectData["subjectname"]?.toString() ?? subjectID;
          credits = subjectData["credits"] is int ? subjectData["credits"] : int.tryParse(subjectData["credits"]?.toString() ?? '');
        }

        if (thu != null) {
          final date = getDateFromThu(thu);

          LopHocSinhVien lop = LopHocSinhVien(
            subjectID: subjectID,
            subjectName: subjectName,
            room: phongHoc,
            thu: thu,
            startTime: gioBatDau,
            endTime: gioKetThuc,
            classID: classID,
            date: date,
            credits: credits,
            teacherName: giangVien,
            semester: hocKy,
            lopHocKey: lopHocKey,
          );

          groupedLopHocSinhVien.putIfAbsent(date, () => []);
          groupedLopHocSinhVien[date]!.add(lop);
        }
      }
    }

    return groupedLopHocSinhVien;
  }

  String getDateFromThu(int thu) {
    final now = DateTime.now();
    final date = now.add(Duration(days: thu - 2));
    return "${date.day}/${date.month}/${date.year}";
  }

  String convertToTiet(String start, String end) {
    if (start == "07:30" && end == "11:30") return "2-6";
    else if (start == "12:30" && end == "16:30") return "7-11";
    else return "None";
  }

  @override
  Widget build(BuildContext context) {
    print("📦 userData: $userData");
    String mssv = userData['mssv'] ?? '';
    print("📚 MSSV: $mssv");

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Thời khoá biểu',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Container(
        color: Colors.white,  // Đặt màu nền là trắng
        child: FutureBuilder<Map<String, List<LopHocSinhVien>>>(
          future: fetchTKBTab(mssv),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            if (snapshot.hasError) {
              return const Center(child: Text("Đã xảy ra lỗi khi tải dữ liệu."));
            }

            if (!snapshot.hasData || snapshot.data == null || snapshot.data!.isEmpty) {
              return const Center(child: Text("Không có thời khoá biểu."));
            }

            final tkbData = snapshot.data!;

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: tkbData.length,
              itemBuilder: (context, index) {
                final date = tkbData.keys.elementAt(index);
                final lopHocs = tkbData[date]!;

                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Thứ ${lopHocs.first.thu} - $date",
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                        color: Colors.red,
                      ),
                    ),
                    const SizedBox(height: 8),
                    ...lopHocs.map(
                          (lop) => Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 1,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: ListTile(
                            contentPadding: const EdgeInsets.all(16),
                            onTap: () {
                              showDialog(
                                context: context,
                                builder: (context) => AlertDialog(
                                  backgroundColor: Colors.grey[100],
                                  title: const Text("Chi tiết môn học"),
                                  content: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      rowInfo(Icons.book, "Môn: ${lop.subjectName}"),
                                      rowInfo(Icons.location_on, "Phòng học: ${lop.room}"),
                                      rowInfo(Icons.group, "Lớp: ${lop.classID}"),
                                      rowInfo(Icons.calendar_today, "Thứ ${lop.thu} - ${lop.date}"),
                                      rowInfo(Icons.schedule, "Tiết: ${convertToTiet(lop.startTime, lop.endTime)}"),
                                      rowInfo(Icons.credit_card, "Tín chỉ: ${lop.credits ?? 'N/A'}"),
                                      rowInfo(Icons.person, "Giảng viên: ${lop.teacherName}"),
                                      rowInfo(Icons.school, "Học kỳ: ${lop.semester}"),
                                    ],
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.pop(context),
                                      child: const Text("Đóng"),
                                    ),
                                  ],
                                ),
                              );
                            },
                            title: Text(
                              lop.subjectName,
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            subtitle: Padding(
                              padding: const EdgeInsets.only(top: 4),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text("Phòng: ${lop.room}"),
                                  Text("Tiết: ${convertToTiet(lop.startTime, lop.endTime)}"),
                                ],
                              ),
                            ),
                            trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        ),
      ),
    );
  }


  Widget rowInfo(IconData icon, String text, {double fontSize = 15}) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: TextStyle(fontSize: fontSize, fontWeight: FontWeight.w500),
            overflow: TextOverflow.visible,
          ),
        ),
      ],
    );
  }
}
