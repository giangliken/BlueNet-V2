// import 'package:flutter/material.dart';
// import 'package:firebase_database/firebase_database.dart';
//
// class LichSuDiemDanhScreen extends StatefulWidget {
//
//   final String mssv;
//   final String subjectName; // 🔹 Thêm dòng này
//   final String lopHocKey;
//   const LichSuDiemDanhScreen({
//     Key? key,
//     required this.mssv,
//     required this.subjectName,
//     required this.lopHocKey,
//   }) : super(key: key);
//
//   @override
//   _LichSuDiemDanhScreenState createState() => _LichSuDiemDanhScreenState();
// }
//
// class _LichSuDiemDanhScreenState extends State<LichSuDiemDanhScreen> {
//   late DatabaseReference attenRef;
//   List<Map<String, dynamic>> danhSach = [];
//
//   @override
//   void initState() {
//     print("Mã số sinh viên ${widget.mssv}");
//     print("Tên môn ${widget.subjectName}");
//     print("Mã lớp học: ${widget.lopHocKey}");
//     super.initState();
//     attenRef = FirebaseDatabase.instance.ref("attendancesessions");
//     _listenForChanges();
//   }
//
//   // Lắng nghe thay đổi trong cơ sở dữ liệu Firebase
//   void _listenForChanges() {
//     attenRef.onValue.listen((event) async {
//       final snapshot = event.snapshot;
//       List<Map<String, dynamic>> newList = [];
//
//       if (snapshot.exists && snapshot.value != null) {
//         final data = Map<String, dynamic>.from(snapshot.value as Map);
//
//         for (var entry in data.entries) {
//           final session = Map<String, dynamic>.from(entry.value);
//
//           // ⚠️ Kiểm tra có đúng môn học không
//           final lopHocId = session['lop_hoc_id']?.toString() ?? '';
//
//           if (lopHocId != widget.lopHocKey) {
//             continue; // Bỏ qua nếu không khớp môn học
//           }
//
//           // ⚠️ Kiểm tra sinh viên có trong danh sách không
//           final students = Map<String, dynamic>.from(session['students'] ?? {});
//           if (students.containsKey(widget.mssv)) {
//             // Nếu 'students[mssv]' là dạng Map chứa 'status'
//             final statusRaw = students[widget.mssv];
//             final trangThai = statusRaw is Map
//                 ? statusRaw['status'] ?? 'Không rõ'
//                 : 'Có mặt'; // fallback nếu lưu kiểu khác
//
//             final ngayTao = session['ngaytao']?.toString() ?? 'Không có ngày';
//             final buoi = session['buoi']?.toString() ?? 'N/A';
//
//             newList.add({
//               'ngay': ngayTao,
//               'buoi': buoi,
//               'status': trangThai.toString(),
//             });
//           }
//         }
//       }
//
//       newList.sort((a, b) {
//         int aBuoi = int.tryParse(a["buoi"].toString()) ?? 0;
//         int bBuoi = int.tryParse(b["buoi"].toString()) ?? 0;
//         return aBuoi.compareTo(bBuoi);
//       });
//
//       setState(() {
//         danhSach = newList;
//       });
//     });
//   }
//
//
//   int _tinhTongSoBuoiVang() {
//     int count = 0;
//     for (var item in danhSach) {
//       if (item['status'] == 'Vắng' || item['status'] == 'Vắng có phép') {
//         count++;
//       }
//     }
//     return count;
//   }
//
//
//
//
//
//
//
//   @override
//   Widget build(BuildContext context) {
//     int tongBuoiVang = _tinhTongSoBuoiVang();
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white, // Nền trắng
//         elevation: 0, // Đổ bóng nhẹ
//         title: Text(widget.subjectName),
//       ),
//       body: danhSach.isEmpty
//           ? Center(child: Text("Giảng viên chưa tạo buổi điểm danh nào!"))
//           : Column(
//         children: [
//           Padding(
//             padding: EdgeInsets.all(12),
//             child: Align(
//               alignment: Alignment.centerLeft,
//               child: RichText(
//                 text: TextSpan(
//                   style: TextStyle(
//                     fontSize: 16,
//                     fontWeight: FontWeight.bold,
//                     color: Colors.black, // màu mặc định cho phần chữ
//                   ),
//                   children: [
//                     TextSpan(text: "Tổng số buổi vắng: "),
//                     TextSpan(
//                       text: "$tongBuoiVang",
//                       style: TextStyle(
//                         color: Colors.red,  // màu đỏ cho biến
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//             ),
//           ),
//
//
//           Expanded(
//             child: ListView.builder(
//               padding: EdgeInsets.all(12),
//               itemCount: danhSach.length,
//               itemBuilder: (context, index) {
//                 final item = danhSach[index];
//                 return Card(
//                   color: Colors.white,
//                   child: ListTile(
//                     title: Text(
//                       "Ngày: ${item['ngay']}",
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                       style: TextStyle(fontSize: 14,fontWeight: FontWeight.bold),
//                     ),
//                     subtitle: Text(
//                       "Buổi: ${item['buoi']}",
//                       maxLines: 1,
//                       overflow: TextOverflow.ellipsis,
//                     ),
//                     trailing: IntrinsicWidth(
//                       child: Container(
//                         padding: EdgeInsets.symmetric(horizontal: 12, vertical: 6),
//                         decoration: BoxDecoration(
//                           color: item['status'] == 'Có mặt'
//                               ? Colors.green
//                               : item['status'] == 'Vắng'
//                               ? Colors.red
//                               : item['status'] == 'Đi trễ'
//                               ? Colors.orange
//                               : item['status'] == 'Vắng có phép'
//                               ? Colors.blueGrey
//                               : Colors.black,
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: Text(
//                           item['status'],
//                           style: TextStyle(
//                             color: Colors.white,
//                             fontWeight: FontWeight.bold,
//                             fontSize: 10,
//                           ),
//                         ),
//                       ),
//                     ),
//                   ),
//                 );
//               },
//             ),
//           ),
//         ],
//       ),
//     );
//   }
// }
