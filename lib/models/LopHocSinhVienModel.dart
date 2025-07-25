class LopHocSinhVien {
  final String subjectID;
  final String subjectName;
  final String room;
  final int thu;
  final String startTime;
  final String endTime;
  final String classID;
  final String date;
  final int? credits;
  final String teacherName;
  final String semester;
  final String lopHocKey;

  LopHocSinhVien({
    required this.subjectID,
    required this.subjectName,
    required this.room,
    required this.thu,
    required this.startTime,
    required this.endTime,
    required this.classID,
    required this.date,
    this.credits,
    required this.teacherName,
    required this.semester,
    required this.lopHocKey,
  });
}