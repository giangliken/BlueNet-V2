import 'package:firebase_database/firebase_database.dart';

class LopHoc {
  final String subjectName;
  final String room;
  final int thu;
  final String startTime;
  final String endTime;
  final String classID;
  final String date;
  final int? credits;


  LopHoc({
    required this.subjectName,
    required this.room,
    required this.thu,
    required this.startTime,
    required this.endTime,
    required this.classID,
    required this.date,
    required this.credits,
  });

}

// Lấy tên môn học từ subjectID
Future<String> getSubjectName(String subjectID) async {
  final DatabaseReference subjectRef = FirebaseDatabase.instance.ref("subjects/$subjectID");
  final snapshot = await subjectRef.get();
  if (snapshot.exists) {
    final subjectData = snapshot.value as Map;
    return subjectData["subjectname"] ?? "Không rõ tên môn";
  } else {
    return "Không tìm thấy môn học";
  }
}
