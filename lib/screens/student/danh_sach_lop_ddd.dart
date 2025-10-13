// import 'package:flutter/material.dart';
// import 'package:bluenet/models/LopHocSinhVienModel.dart';
// import 'package:bluenet/screens/student/cac_buoi_ddd.dart';
// import 'package:firebase_database/firebase_database.dart';
//
// import 'BluetoothAdvertiseScreen.dart';
//
// class DanhSachLopHocScreen extends StatefulWidget {
//   final Map<String, dynamic> userData;
//   const DanhSachLopHocScreen({Key? key, required this.userData}) : super(key: key);
//   @override
//   State<DanhSachLopHocScreen> createState() => _DanhSachLopHocScreenState();
// }
//
// class _DanhSachLopHocScreenState extends State<DanhSachLopHocScreen> {
//   late Future<List<LopHocSinhVien>> _lopHocFuture;
//
//   @override
//   void initState() {
//     super.initState();
//     _lopHocFuture = fetchDanhSachLopHoc(widget.userData["mssv"]);
//   }
//
//   Future<List<LopHocSinhVien>> fetchDanhSachLopHoc(String mssv) async {
//     final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc");
//     final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects");
//
//     final snapshot = await lopHocRef.get();
//     final data = (snapshot.value as Map<Object?, Object?>?)?.cast<String, dynamic>();
//
//     List<LopHocSinhVien> danhSachLop = [];
//
//     if (data != null) {
//       for (var entry in data.entries) {
//         final lopHocKey = entry.key; // "SPACE040701"
//         print("Mã lớp học (Firebase Key): $lopHocKey");
//         final value = Map<String, dynamic>.from(entry.value);
//         final studentMap = value["danh_sach_sinh_vien"];
//         final studentList = studentMap is Map ? studentMap.keys.map((e) => e.toString()).toList() : [];
//         final namHoc = value["nam_hoc"]?.toString() ?? "";
//
//         if (namHoc != "2025") continue;
//         if (!studentList.contains(mssv)) continue;
//
//         final classID = value["classid"]?.toString() ?? "";
//         final subjectID = value["subjectid"]?.toString() ?? "";
//         final hocKy = value["hoc_ky"]?.toString() ?? "";
//
//         String subjectName = subjectID;
//         int? credits;
//
//         final subjectSnapshot = await subjectRef.child(subjectID).get();
//         if (subjectSnapshot.exists && subjectSnapshot.value != null) {
//           final subjectData = Map<String, dynamic>.from(subjectSnapshot.value as Map);
//           subjectName = subjectData["subjectname"]?.toString() ?? subjectID;
//           credits = subjectData["credits"] is int
//               ? subjectData["credits"]
//               : int.tryParse(subjectData["credits"]?.toString() ?? '');
//         }
//         print("Năm học: $namHoc");
//         print("Mã lớp: $classID");
//         print("Tên môn: $subjectName");
//         print("Học kỳ $hocKy");
//
//         LopHocSinhVien lop = LopHocSinhVien(
//           subjectID: subjectID,
//           subjectName: subjectName,
//           room: "", // Không cần room ở đây
//           thu: 0,
//           startTime: "",
//           endTime: "",
//           classID: classID,
//           date: "",
//           credits: credits,
//           teacherName: "",
//           semester: hocKy,
//           lopHocKey: lopHocKey,
//         );
//
//         danhSachLop.add(lop);
//       }
//     }
//
//     return danhSachLop;
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         title: Text('Danh sách học phần'),
//         actions: [
//           IconButton(
//             icon: Icon(Icons.refresh),
//             onPressed: () {
//               setState(() {
//                 _lopHocFuture = fetchDanhSachLopHoc(widget.userData["mssv"]); // gọi lại future
//               });
//             },
//           ),
//         ],
//         bottom: PreferredSize(
//           preferredSize: Size.fromHeight(40),
//           child: Container(
//             alignment: Alignment.centerLeft,
//             padding: EdgeInsets.symmetric(horizontal: 16),
//             color: Colors.white,
//             child: Row(
//               children: [
//                 Text('Tất cả', style: TextStyle(fontWeight: FontWeight.bold)),
//                 SizedBox(width: 16),
//                 Text('Học kỳ 2 - Năm học 2024-2025', style: TextStyle(color: Colors.grey[700])),
//               ],
//             ),
//           ),
//         ),
//       ),
//       body: FutureBuilder<List<LopHocSinhVien>>(
//         future: _lopHocFuture,
//         builder: (context, snapshot) {
//           if (snapshot.connectionState == ConnectionState.waiting) {
//             return const Center(child: CircularProgressIndicator());
//           }
//
//           if (snapshot.hasError) {
//             return Center(child: Text("Lỗi: ${snapshot.error}"));
//           }
//
//           final danhSach = snapshot.data ?? [];
//
//           if (danhSach.isEmpty) {
//             return const Center(child: Text("Không có lớp học nào."));
//           }
//
//           return ListView(
//             padding: EdgeInsets.all(12),
//             children: [
//               Container(
//                 padding: EdgeInsets.symmetric(vertical: 8, horizontal: 12),
//                 decoration: BoxDecoration(
//                   color: Colors.grey[200],
//                   borderRadius: BorderRadius.circular(4),
//                 ),
//                 child: Text(
//                   'Học kỳ 2 - Năm học 2024-2025',
//                   style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
//                 ),
//               ),
//               SizedBox(height: 12),
//               ...danhSach.map((lop) => GestureDetector(
//                 onTap: () {
//                   Navigator.push(
//                     context,
//                     MaterialPageRoute(
//                       builder: (_) => LichSuDiemDanhScreen(
//                         mssv: widget.userData["mssv"],
//                         subjectName:lop.subjectName,
//                         lopHocKey: lop.lopHocKey,
//                       ),
//                     ),
//                   );
//                 },
//                 child: Card(
//                   color: Colors.white,
//                   elevation: 1,
//                   margin: EdgeInsets.symmetric(vertical: 6),
//                   child: Padding(
//                     padding: EdgeInsets.all(12),
//                     child: Column(
//                       crossAxisAlignment: CrossAxisAlignment.start,
//                       children: [
//                         Text('${lop.subjectName} (${lop.subjectID})',
//                             style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
//                         //Text('Học kỳ: ${lop.semester}', style: TextStyle(color: Colors.grey[700])),
//                         SizedBox(height: 4),
//
//                         SizedBox(height: 4),
//                         Row(
//                           mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                           children: [
//                             Text("TC: ${lop.credits}"),
//                             Text("Mã lớp: ${lop.classID}"),
//                           ],
//                         )
//                         //Text('TC: ${lop.credits}  Mã lớp: ${lop.classID}'),
//                       ],
//                     ),
//                   ),
//                 ),
//               )).toList(),
//             ],
//           );
//         },
//       ),
//     );
//   }
// }
