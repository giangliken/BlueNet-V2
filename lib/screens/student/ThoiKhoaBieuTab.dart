import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config.dart';
import '../../models/SinhVienViewModel/ThoiKhoaBieuViewModel.dart';
import '../../services/network.dart';

class TKBTab extends StatefulWidget {
  final Map<String, dynamic> userData;
  const TKBTab({Key? key, required this.userData}) : super(key: key);

  @override
  State<TKBTab> createState() => _TKBTabState();
}

class _TKBTabState extends State<TKBTab> {
  late DateTime _currentMonday;
  DateTime? _minMonday;
  DateTime? _maxMonday;

  @override
  void initState() {
    super.initState();
    _currentMonday = _getMonday(DateTime.now());
  }



  DateTime _getMonday(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day); // reset về 00:00:00
  }


  DateTime _getSunday(DateTime monday) {
    final sunday = monday.add(const Duration(days: 6));
    return DateTime(sunday.year, sunday.month, sunday.day); // reset về 00:00:00
  }

  void _prevWeek() {
    if (_minMonday != null && _currentMonday.isAfter(_minMonday!)) {
      setState(() {
        _currentMonday = _currentMonday.subtract(const Duration(days: 7));
      });
    }
  }

  void _nextWeek() {
    if (_maxMonday != null && _currentMonday.isBefore(_maxMonday!)) {
      setState(() {
        _currentMonday = _currentMonday.add(const Duration(days: 7));
      });
    }
  }

  Future<void> _reloadTKB() async {
    setState(() {});
  }


  Future<List<ThoiKhoaBieuViewModel>> fetchTKB(String mssv) async {
    try {
      final response = await dio.get(
        '${AppConfig.apiBaseUrl}/api/thoikhoabieusinhvien/$mssv',
        options: Options(
          headers: {'Content-Type': 'application/json'},
          // Timeout tổng cộng 10s (10000 ms)
          sendTimeout: Duration(seconds: 10),
          receiveTimeout: Duration(seconds: 10),
          // connectTimeout cũ bị deprecated, nên dùng Duration như này nha
        ),
      );

      if (response.statusCode == 200) {
        final tkbResponse = ThoiKhoaBieuResponse.fromJson(response.data);
        return tkbResponse.data;
      } else {
        throw Exception('Failed to load TKB: ${response.statusCode}\n${response.data}');
      }
    } on DioException catch (e) {
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Hết thời gian chờ, máy chủ không phản hồi (timeout 10s)');
      } else if (e.type == DioExceptionType.badResponse) {
        throw Exception('Máy chủ trả về lỗi: ${e.response?.statusCode}');
      } else if (e.type == DioExceptionType.unknown) {
        throw Exception('Mất kết nối mạng hoặc không xác định (network error)');
      } else {
        throw Exception('Lỗi không xác định: ${e.message}');
      }
    } catch (e) {
      throw Exception('Đã xảy ra lỗi: $e');
    }
  }



  String _fmtDate(DateTime date) {
    return "${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}";
  }

  Map<int, List<ThoiKhoaBieuViewModel>> groupByThu(List<ThoiKhoaBieuViewModel> list) {
    final map = <int, List<ThoiKhoaBieuViewModel>>{};
    for (var tkb in list) {
      map.putIfAbsent(tkb.thu, () => []).add(tkb);
    }
    return map;
  }


  // Convert giờ sang tiết (theo chuẩn bạn gửi)
  int toTiet(String gio) {
    if (gio.isEmpty) return 0;
    final parts = gio.split(":");
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final time = hour * 60 + minute;
    if (time < 450) return 1;      // 07:30
    if (time <= 495) return 2;     // 08:15
    if (time <= 540) return 3;     // 09:00
    if (time <= 605) return 4;     // 10:05
    if (time <= 650) return 5;     // 10:50
    if (time <= 695) return 6;     // 11:35
    if (time <= 795) return 7;     // 13:15
    if (time <= 835) return 8;     // 13:55
    if (time <= 885) return 9;     // 14:45
    if (time <= 950) return 10;    // 15:50
    if (time <= 995) return 11;    // 16:35
    if (time <= 1040) return 12;   // 17:20
    if (time <= 1125) return 13;   // 18:45
    if (time <= 1170) return 14;   // 19:30
    return 15;
  }

  void _initMinMaxMondayIfNeeded(List<ThoiKhoaBieuViewModel> tkbList) {
    if (_minMonday == null || _maxMonday == null) {
      final allNgayHoc = tkbList.map((e) => e.ngayHoc).toList();
      final minDate = allNgayHoc.reduce((a, b) => a.isBefore(b) ? a : b);
      final maxDate = allNgayHoc.reduce((a, b) => a.isAfter(b) ? a : b);
      _minMonday = _getMonday(minDate);
      _maxMonday = _getMonday(maxDate);
    }
  }


  @override
  Widget build(BuildContext context) {
    String mssv = widget.userData['mssv'] ?? '';
    final accessToken = widget.userData['accessToken'] ?? '';
    final mondayStr = DateFormat('dd/MM/yyyy').format(_currentMonday);
    final sundayStr = DateFormat('dd/MM/yyyy').format(_getSunday(_currentMonday));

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
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {}); // Gọi lại để reload future
        },
        child: FutureBuilder<List<ThoiKhoaBieuViewModel>>(
          future: fetchTKB(mssv),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  snapshot.error.toString(),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              return const Center(child: Text("Không có thời khoá biểu."));
            }

            // --- Update min/max week lần đầu tiên khi có data ---
            _initMinMaxMondayIfNeeded(snapshot.data!);

            // Filter chỉ hiển thị các lịch thuộc tuần đang chọn
            final currentMonday = _currentMonday;
            final currentSunday = _getSunday(currentMonday);
            final filteredData = snapshot.data!.where((lop) {
              return !lop.ngayHoc.isBefore(currentMonday) && !lop.ngayHoc.isAfter(currentSunday);
            }).toList();

            print("Tuần đang xem: $currentMonday - $currentSunday");
            print("Danh sách hiển thị tuần này:");
            for (var lop in filteredData) {
              print("  ${lop.tenMonHoc}, ngày: ${lop.ngayHoc}");
            }

            // print("Tuần đang xem: $currentMonday - $currentSunday");
            // for (var lop in snapshot.data!) {
            //   print("Buổi học: ${lop.tenMonHoc}, ngày: ${lop.ngayHoc}");
            // }

            if (filteredData.isEmpty) {
              return Column(
                children: [
                  _buildWeekBar(mondayStr, sundayStr,
                    _minMonday == null || _currentMonday.isAtSameMomentAs(_minMonday!) ? false : true,
                    _maxMonday == null || _currentMonday.isAtSameMomentAs(_maxMonday!) ? false : true,
                  ),
                  const Expanded(child: Center(child: Text("Không có lịch học tuần này."))),
                ],
              );
            }

            final grouped = groupByThu(filteredData);

            return Column(
              children: [
                _buildWeekBar(
                  mondayStr,
                  sundayStr,
                  _minMonday == null || _currentMonday.isAtSameMomentAs(_minMonday!) ? false : true,
                  _maxMonday == null || _currentMonday.isAtSameMomentAs(_maxMonday!) ? false : true,
                ),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 0, vertical: 2),
                    itemCount: grouped.length,
                    itemBuilder: (context, index) {
                      final thu = grouped.keys.elementAt(index);
                      final listByThu = grouped[thu]!;
                      final dateOfThisWeek = listByThu.first.ngayHoc;
                      final dateStr = _fmtDate(dateOfThisWeek);

                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Thêm Divider vào đầu, nhưng không thêm ở phần tử đầu tiên (index == 0)
                          if (index != 0)
                            const Divider(height: 18, thickness: 1, color: Color(0xFFE0E0E0)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 3),
                            child: Text(
                              "${listByThu.first.thuStr}, $dateStr",
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 16,
                                color: Colors.red,
                              ),
                            ),
                          ),
                          ...listByThu.map(
                                (lop) {
                              final tietBD = toTiet(lop.gioBatDau);
                              final tietKT = toTiet(lop.gioKetThuc);
                              return Container(
                                margin: const EdgeInsets.symmetric(horizontal: 0, vertical: 0),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(10),
                                  //border: Border.all(color: Colors.grey.shade300),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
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
                                            rowInfo(Icons.book, "Môn: ${lop.maMonHoc}, ${lop.tenMonHoc}"),
                                            SizedBox(height: 8,),
                                            rowInfo(
                                              Icons.calendar_today,
                                              "${lop.thuStr}, ${_fmtDate(lop.ngayHoc)}",
                                            ),
                                            SizedBox(height: 8,),
                                            rowInfo(Icons.schedule, "Tiết: ${toTiet(lop.gioBatDau)} - ${toTiet(lop.gioKetThuc)}"),
                                            SizedBox(height: 8,),
                                            rowInfo(Icons.location_on, "Phòng học: ${lop.maPhongHoc}"),
                                            SizedBox(height: 8,),
                                            rowInfo(Icons.group, "Lớp: ${lop.maLopHocPhan}"),
                                            SizedBox(height: 8,),
                                            rowInfo(Icons.person, "Giảng viên: ${lop.tenGiangVien}"),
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
                                  leading: Column(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    crossAxisAlignment: CrossAxisAlignment.center,
                                    children: [
                                      const Text("Tiết", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                                      Text(
                                        "$tietBD-$tietKT",
                                        style: const TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: Colors.black,
                                          fontSize: 16,
                                        ),
                                      ),
                                    ],
                                  ),
                                  title: Text(
                                    lop.tenMonHoc,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: 16,
                                      color: Colors.black,
                                    ),
                                  ),
                                  subtitle: Padding(
                                    padding: const EdgeInsets.only(top: 2),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          "Phòng: ${lop.maPhongHoc}",
                                          style: TextStyle(color: Colors.grey[800]),
                                        ),
                                      ],
                                    ),
                                  ),
                                  trailing: const Icon(Icons.chevron_right, size: 22),
                                ),
                              );
                            },
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),)
    );
  }

  Widget _buildWeekBar(String mondayStr, String sundayStr, bool enablePrev, bool enableNext) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          IconButton(
            onPressed: enablePrev ? _prevWeek : null,
            icon: const Icon(Icons.chevron_left, color: Colors.black),
            iconSize: 30,
            tooltip: "Tuần trước",
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Center(
              child: Text(
                "$mondayStr - $sundayStr",
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontSize: 16,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: enableNext ? _nextWeek : null,
            icon: const Icon(Icons.chevron_right, color: Colors.black),
            iconSize: 30,
            tooltip: "Tuần sau",
          ),
        ],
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
