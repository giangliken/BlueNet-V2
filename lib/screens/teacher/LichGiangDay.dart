// import 'package:firebase_database/firebase_database.dart';
// import 'package:flutter/material.dart';
//
//
// class LichGiangDay extends StatelessWidget {
//   final Map<String, dynamic> userData;
//
//   const LichGiangDay({Key? key, required this.userData}) : super(key: key);
//
//   // Future<Map<String, List<LopHoc>>> fetchLichGiangDay(String magv) async {
//   //   final DatabaseReference lopHocRef = FirebaseDatabase.instance.ref("lop_hoc");
//   //   final studentRef = FirebaseDatabase.instance.ref("students");
//   //   final subjectRef = FirebaseDatabase.instance.ref("subjects");
//   //
//   //   final snapshot = await lopHocRef.get();
//   //   final data = snapshot.value as Map?;
//   //   Map<String, List<LopHoc>> groupedLopHoc = {}; // Sử dụng Map để nhóm theo ngày
//   //
//   //   if (data != null) {
//   //     for (var entry in data.entries) {
//   //       final value = entry.value as Map;
//   //       final giangVienID = value["giang_vien_phu_trach"]?.toString() ?? "";
//   //
//   //       // CHỈ XỬ LÝ nếu giảng viên phụ trách trùng với magv
//   //       if (giangVienID == magv) {
//   //         final studentSnapshot = await studentRef.child(giangVienID).get();
//   //         final studentData = studentSnapshot.value as Map?;
//   //         final classID = value["classid"]?.toString() ?? "";
//   //
//   //         final lich = value["lich_hoc"] as Map?;
//   //         final thu = lich?["thu"] as int?;
//   //         final phongHoc = lich?["phong_hoc"]?.toString() ?? "";
//   //         final gioBatDau = lich?["gio_bat_dau"]?.toString() ?? "";
//   //         final gioKetThuc = lich?["gio_ket_thuc"]?.toString() ?? "";
//   //         final subjectID = value["subjectid"]?.toString() ?? "";
//   //         String subjectName = subjectID;
//   //         int? credits;
//   //
//   //         final subjectSnapshot = await subjectRef.child(subjectID).get();
//   //         final subjectData = subjectSnapshot.value as Map?;
//   //         if (subjectData != null) {
//   //           subjectName = subjectData["subjectname"]?.toString() ?? subjectID;
//   //           credits = int.tryParse(subjectData["credits"]?.toString() ?? '');
//   //         }
//   //
//   //         if (thu != null) {
//   //           final date = getDateFromThu(thu);
//   //           LopHoc lop = LopHoc(
//   //             subjectName: subjectName,
//   //             room: phongHoc,
//   //             thu: thu,
//   //             startTime: gioBatDau,
//   //             endTime: gioKetThuc,
//   //             classID: classID,
//   //             date: date,
//   //             credits: credits,
//   //           );
//   //
//   //           // Thêm vào nhóm theo ngày
//   //           if (!groupedLopHoc.containsKey(date)) {
//   //             groupedLopHoc[date] = [];
//   //           }
//   //           groupedLopHoc[date]?.add(lop);
//   //         }
//   //       }
//   //     }
//   //   }
//   //
//   //   return groupedLopHoc;
//   // }
//
//   String getDateFromThu(int thu) {
//     final now = DateTime.now();
//     final date = now.add(Duration(days: thu - 2));
//     return "${date.day}/${date.month}/${date.year}";
//   }
//
//   String convertToTiet(String start, String end) {
//     if (start == "07:30" && end == "11:30") return "2-6";
//     else if (start == "12:30" && end == "16:30") return "7-11";
//     else return "None";
//   }
//
//   @override
//   Widget build(BuildContext context) {
//     String magv = userData['mssv'] ?? '';
//     print("MSSV hoặc mã giảng viên: $magv");
//
//     return Scaffold(
//       backgroundColor: Colors.white,
//       appBar: AppBar(
//         backgroundColor: Colors.white,
//         title: const Text(
//           'Lịch giảng dạy',
//           style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
//         ),
//       ),
//       body: SingleChildScrollView(
//         child: Padding(
//           padding: const EdgeInsets.all(16.0),
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.center,
//             children: [
//               FutureBuilder<Map<String, List<LopHoc>>>(
//                 future: fetchLichGiangDay(magv),
//                 builder: (context, snapshot) {
//                   if (snapshot.connectionState == ConnectionState.waiting) {
//                     return SizedBox(
//                       height: MediaQuery.of(context).size.height * 0.5,
//                       child: const Center(
//                         child: CircularProgressIndicator(),
//                       ),
//                     );
//                   }
//
//                   if (!snapshot.hasData || snapshot.data!.isEmpty) {
//                     return Center(child: Text("Không có lịch giảng dạy."));
//                   }
//
//                   final groupedData = snapshot.data!;
//
//                   return Column(
//                     children: groupedData.entries.map((entry) {
//                       final date = entry.key;
//                       final lopHocs = entry.value;
//                       return Padding(
//                         padding: const EdgeInsets.symmetric(vertical: 8),
//                         child: Column(
//                           crossAxisAlignment: CrossAxisAlignment.start,
//                           children: [
//                             // Đây là dòng được bổ sung:
//                             Text(
//                               "Thứ ${lopHocs.first.thu} - $date",
//                               style: const TextStyle(
//                                 fontWeight: FontWeight.bold,
//                                 fontSize: 16,
//                                 color: Colors.red,
//                               ),
//                             ),
//                             const SizedBox(height: 8), // Thêm một khoảng cách nhỏ
//                             ...List.generate(lopHocs.length, (index) {
//                               final lop = lopHocs[index];
//
//                               return Column(
//                                 children: [
//                                   InkWell(
//                                     onTap: () {
//                                       showDialog(
//                                         context: context,
//                                         builder: (context) => AlertDialog(
//                                           backgroundColor: Colors.grey[300],
//                                           title: const Text("Chi tiết lịch giảng dạy"),
//                                           content: Column(
//                                             crossAxisAlignment: CrossAxisAlignment.start,
//                                             mainAxisSize: MainAxisSize.min,
//                                             children: [
//                                               Row(
//                                                 crossAxisAlignment: CrossAxisAlignment.center,
//                                                 children: [
//                                                   const Icon(Icons.book, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Expanded(
//                                                     child: Text(
//                                                       "Môn: ${lop.subjectName}",
//                                                       style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
//                                                       overflow: TextOverflow.visible,
//                                                       softWrap: true,
//                                                     ),
//                                                   ),
//                                                 ],
//                                               ),
//                                               const SizedBox(height: 4),
//                                               Row(
//                                                 children: [
//                                                   const Icon(Icons.location_on, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Text("Phòng học: ${lop.room}"),
//                                                 ],
//                                               ),
//                                               const SizedBox(height: 4),
//                                               Row(
//                                                 children: [
//                                                   const Icon(Icons.group, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Text("Lớp: ${lop.classID}"),
//                                                 ],
//                                               ),
//                                               const SizedBox(height: 4),
//                                               Row(
//                                                 children: [
//                                                   const Icon(Icons.calendar_today, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Text("Thứ ${lop.thu} - ${lop.date}"),
//                                                 ],
//                                               ),
//                                               const SizedBox(height: 4),
//                                               Row(
//                                                 children: [
//                                                   const Icon(Icons.schedule, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Text("Tiết: ${convertToTiet(lop.startTime, lop.endTime)}"),
//                                                 ],
//                                               ),
//                                               Row(
//                                                 children: [
//                                                   const Icon(Icons.credit_card, size: 16, color: Colors.grey),
//                                                   const SizedBox(width: 8),
//                                                   Text("Tín chỉ: ${lop.credits ?? 'N/A'}"),
//                                                 ],
//                                               ),
//                                             ],
//                                           ),
//                                           actions: [
//                                             TextButton(
//                                               onPressed: () => Navigator.of(context).pop(),
//                                               child: const Text("Đóng"),
//                                             ),
//                                           ],
//                                         ),
//                                       );
//                                     },
//                                     child: Container(
//                                       padding: const EdgeInsets.all(16),
//                                       child: Column(
//                                         crossAxisAlignment: CrossAxisAlignment.start,
//                                         children: [
//                                           const SizedBox(height: 8),
//                                           Row(
//                                             mainAxisAlignment: MainAxisAlignment.center, // Căn giữa theo chiều ngang
//                                             crossAxisAlignment: CrossAxisAlignment.center, // Căn giữa theo chiều dọc
//                                             children: [
//                                               SizedBox(
//                                                 width: 100, // hoặc 80, tuỳ thiết kế của bạn
//                                                 child: Text(
//                                                   "Tiết ${convertToTiet(lop.startTime, lop.endTime)}",
//                                                   style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
//                                                 ),
//                                               ),
//                                               const SizedBox(width: 8),
//                                               Expanded(
//                                                 flex: 8,
//                                                 child: Column(
//                                                   crossAxisAlignment: CrossAxisAlignment.start,
//                                                   children: [
//                                                     Row(
//                                                       children: [
//                                                         const Icon(Icons.book, size: 16, color: Colors.grey),
//                                                         const SizedBox(width: 8),
//                                                         Expanded(
//                                                           child: Text(
//                                                             "Môn: ${lop.subjectName}",
//                                                             style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w500),
//                                                           ),
//                                                         ),
//                                                       ],
//                                                     ),
//                                                     const SizedBox(height: 2),
//                                                     Row(
//                                                       children: [
//                                                         const Icon(Icons.location_on, size: 16, color: Colors.grey),
//                                                         const SizedBox(width: 8),
//                                                         Text("Phòng: ${lop.room}", style: const TextStyle(fontSize: 14)),
//                                                       ],
//                                                     ),
//                                                     const SizedBox(height: 2),
//                                                     Row(
//                                                       children: [
//                                                         const Icon(Icons.group, size: 16, color: Colors.grey),
//                                                         const SizedBox(width: 8),
//                                                         Text("Lớp: ${lop.classID}", style: const TextStyle(fontSize: 14)),
//                                                       ],
//                                                     ),
//                                                   ],
//                                                 ),
//                                               ),
//                                               const Icon(Icons.arrow_forward_ios, size: 18, color: Colors.grey),
//                                             ],
//                                           ),
//                                         ],
//                                       ),
//                                     ),
//                                   ),
//                                   if (index != lopHocs.length - 1) const Divider(height: 1, thickness: 1),
//                                 ],
//                               );
//                             }),
//                           ],
//                         ),
//                       );
//                     }).toList(),
//                   );
//
//                 },
//               ),
//
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
