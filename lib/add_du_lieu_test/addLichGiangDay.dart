//Thêm dữ liệu mẫu
import 'package:firebase_database/firebase_database.dart';

Future<void> addLopHocSample() async {
  final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc");

  // ID cho node mới (nên duy nhất)
  String lopHocID = "SPACE040703";

  // Dữ liệu lớp học
  final Map<String, dynamic> data = {
    "classid": "22DTHG2",
    "danh_sach_sinh_vien": {
      "2280600761": ""
    },
    "giang_vien_phu_trach": 2280600761,
    "hoc_ky": "2A",
    "lich_hoc": {
      "gio_bat_dau": "12:30",
      "gio_ket_thuc": "16:30",
      "phong_hoc": "E1.09.10",
      "thu": 4
    },
    "nam_hoc": 2025,
    "subjectid": "COS138"
  };

  try {
    await lopHocRef.child(lopHocID).set(data);
    print("✅ Thêm lớp học thành công với ID: $lopHocID");
  } catch (e) {
    print("❌ Lỗi khi thêm lớp học: $e");
  }
}