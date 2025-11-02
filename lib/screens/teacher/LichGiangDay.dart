import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../../config.dart';
import '../../models/GiangVienViewModel/LichGiangDayViewModel.dart';
import '../../services/network.dart';

class LichGiangDay extends StatefulWidget {
  final Map<String, dynamic> userData;
  const LichGiangDay({Key? key, required this.userData}) : super(key: key);

  @override
  State<LichGiangDay> createState() => _LichGiangDayState();
}

class _LichGiangDayState extends State<LichGiangDay> {
  late DateTime _currentMonday;
  DateTime? _minMonday;
  DateTime? _maxMonday;
  bool _isWeekView = true; // true = lịch tuần, false = lịch ngày
  DateTime _selectedDate = DateTime.now();

  @override
  void initState() {
    super.initState();
    _initializeDateFormatting();
    _currentMonday = _getMonday(DateTime.now());
  }

  Future<void> _initializeDateFormatting() async {
    await initializeDateFormatting('vi');
  }

  DateTime _getMonday(DateTime date) {
    final monday = date.subtract(Duration(days: date.weekday - 1));
    return DateTime(monday.year, monday.month, monday.day);
  }

  DateTime _getSunday(DateTime monday) => monday.add(const Duration(days: 6));

  void _prevWeek() {
    if (_minMonday != null && _currentMonday.isAfter(_minMonday!)) {
      setState(() => _currentMonday = _currentMonday.subtract(const Duration(days: 7)));
    }
  }

  void _nextWeek() {
    if (_maxMonday != null && _currentMonday.isBefore(_maxMonday!)) {
      setState(() => _currentMonday = _currentMonday.add(const Duration(days: 7)));
    }
  }

  void _prevDay() {
    setState(() => _selectedDate = _selectedDate.subtract(const Duration(days: 1)));
  }

  void _nextDay() {
    setState(() => _selectedDate = _selectedDate.add(const Duration(days: 1)));
  }
  String getThuLabel(int weekday) {
    switch (weekday) {
      case 1:
        return "Thứ 2";
      case 2:
        return "Thứ 3";
      case 3:
        return "Thứ 4";
      case 4:
        return "Thứ 5";
      case 5:
        return "Thứ 6";
      case 6:
        return "Thứ 7";
      case 7:
        return "Chủ nhật";
      default:
        return "Không rõ";
    }
  }
  Future<List<LichGiangDayViewModel>> fetchLichGiangDay(String maGV) async {
    try {
      final response = await dio.get(
        '${AppConfig.apiBaseUrl}/api/lichgiangday/$maGV',
        options: Options(
          headers: {'Content-Type': 'application/json'},
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (response.statusCode == 200) {
        final lichResponse = LichGiangDayResponse.fromJson(response.data);
        return lichResponse.data;
      } else {
        throw Exception('Không thể tải lịch giảng dạy: ${response.statusCode}');
      }
    } on DioException catch (e) {
      throw Exception('Lỗi kết nối: ${e.message}');
    }
  }

  String _fmtDate(DateTime? date) {
    if (date == null) return "Không rõ";
    return DateFormat('dd/MM/yyyy').format(date);
  }

  Map<int, List<LichGiangDayViewModel>> groupByThu(List<LichGiangDayViewModel> list) {
    final map = <int, List<LichGiangDayViewModel>>{};
    for (var item in list) {
      if (item.ngay != null) {
        map.putIfAbsent(item.ngay!.weekday, () => []).add(item);
      }
    }
    return map;
  }

  int toTiet(String gio) {
    if (gio.isEmpty) return 0;
    final parts = gio.split(":");
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final time = hour * 60 + minute;
    if (time < 450) return 1; // 07:30
    if (time <= 495) return 2;
    if (time <= 540) return 3;
    if (time <= 605) return 4;
    if (time <= 650) return 5;
    if (time <= 695) return 6;
    if (time <= 795) return 7;
    if (time <= 835) return 8;
    if (time <= 885) return 9;
    if (time <= 950) return 10;
    if (time <= 995) return 11;
    if (time <= 1040) return 12;
    if (time <= 1125) return 13;
    if (time <= 1170) return 14;
    return 15;
  }

  void _initMinMaxMondayIfNeeded(List<LichGiangDayViewModel> list) {
    if (_minMonday == null || _maxMonday == null) {
      final allDates = list.map((e) => e.ngay!).toList();
      final minDate = allDates.reduce((a, b) => a.isBefore(b) ? a : b);
      final maxDate = allDates.reduce((a, b) => a.isAfter(b) ? a : b);
      _minMonday = _getMonday(minDate);
      _maxMonday = _getMonday(maxDate);
    }
  }

  @override
  Widget build(BuildContext context) {
    String maGV = widget.userData['username'] ?? '';
    final mondayStr = DateFormat('dd/MM/yyyy').format(_currentMonday);
    final sundayStr = DateFormat('dd/MM/yyyy').format(_getSunday(_currentMonday));
    final dayStr = DateFormat('EEEE, dd/MM/yyyy', 'vi').format(_selectedDate);

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lịch giảng dạy',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: Row(
              children: [
                TextButton(
                  onPressed: () => setState(() => _isWeekView = true),
                  style: TextButton.styleFrom(
                    backgroundColor: _isWeekView ? Colors.blue : Colors.grey[200],
                    foregroundColor: _isWeekView ? Colors.white : Colors.black87,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("Tuần"),
                ),
                const SizedBox(width: 6),
                TextButton(
                  onPressed: () => setState(() => _isWeekView = false),
                  style: TextButton.styleFrom(
                    backgroundColor: !_isWeekView ? Colors.blue : Colors.grey[200],
                    foregroundColor: !_isWeekView ? Colors.white : Colors.black87,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                  ),
                  child: const Text("Ngày"),
                ),
              ],
            ),
          ),
        ],
      ),
      body: FutureBuilder<List<LichGiangDayViewModel>>(
        future: fetchLichGiangDay(maGV),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text(snapshot.error.toString(), style: const TextStyle(color: Colors.red)));
          }
          if (!snapshot.hasData) {
            return const Center(
              child: Text(
                "Không có dữ liệu hiển thị.",
                style: TextStyle(fontSize: 16, color: Colors.grey),
              ),
            );
          }

          final data = snapshot.data;
          if (data == null || data.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  Icon(Icons.event_busy, size: 64, color: Colors.grey),
                  SizedBox(height: 12),
                  Text(
                    "Không có lịch giảng dạy.",
                    style: TextStyle(fontSize: 16, color: Colors.grey),
                  ),
                ],
              ),
            );
          }

          _initMinMaxMondayIfNeeded(snapshot.data!);
          final list = snapshot.data!;

          if (_isWeekView) {
            final currentMonday = _currentMonday;
            final currentSunday = _getSunday(currentMonday);
            final filteredData = list.where((lich) {
              return !lich.ngay!.isBefore(currentMonday) && !lich.ngay!.isAfter(currentSunday);
            }).toList();

            final grouped = groupByThu(filteredData);

            return Column(
              children: [
                _buildWeekBar(mondayStr, sundayStr, true, true),
                Expanded(
                  child: grouped.isEmpty
                      ? const Center(child: Text("Không có lịch tuần này."))
                      : ListView.builder(
                    itemCount: grouped.length,
                    itemBuilder: (context, index) {
                      final thu = grouped.keys.elementAt(index);
                      final listThu = grouped[thu]!;
                      final dateStr = _fmtDate(listThu.first.ngay!);
                      return _buildDayGroup(thu, dateStr, listThu);
                    },
                  ),
                ),
              ],
            );
          } else {
            final filteredData = list.where((lich) {
              return DateUtils.isSameDay(lich.ngay!, _selectedDate);
            }).toList();

            return Column(
              children: [
                _buildDayBar(dayStr),
                Expanded(
                  child: filteredData.isEmpty
                      ? const Center(child: Text("Không có lịch ngày này."))
                      : _buildDayGroup(_selectedDate.weekday, _fmtDate(_selectedDate), filteredData),
                ),
              ],
            );
          }
        },
      ),
    );
  }

  Widget _buildWeekBar(String mondayStr, String sundayStr, bool enablePrev, bool enableNext) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          IconButton(onPressed: enablePrev ? _prevWeek : null, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Center(
              child: Text(
                "$mondayStr - $sundayStr",
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          IconButton(onPressed: enableNext ? _nextWeek : null, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }

  Widget _buildDayBar(String dayStr) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8.0),
      child: Row(
        children: [
          IconButton(onPressed: _prevDay, icon: const Icon(Icons.chevron_left)),
          Expanded(
            child: Center(
              child: Text(
                dayStr,
                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
            ),
          ),
          IconButton(onPressed: _nextDay, icon: const Icon(Icons.chevron_right)),
        ],
      ),
    );
  }

  Widget _buildDayGroup(int thu, String dateStr, List<LichGiangDayViewModel> list) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (list.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "${getThuLabel(thu)}, $dateStr",
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red),
                ),
                const Divider(thickness: 1.5, color: Colors.black54), // 🔹 đường liền
              ],
            ),
          ),
        ...list.mapIndexed((i, lich) {
          final tietBD = toTiet(lich.gioBatDau);
          final tietKT = toTiet(lich.gioKetThuc);
          final tile = ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 0),
            onTap: () {
              showDialog(
                context: context,
                builder: (context) => AlertDialog(
                  backgroundColor: Colors.grey[100],
                  title: const Text("Chi tiết lịch giảng dạy"),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      rowInfo(Icons.book, "Môn: ${lich.tenMonHoc}"),
                      rowInfo(Icons.class_, "Lớp HP: ${lich.maLopHocPhan}"),
                      rowInfo(Icons.schedule, "Tiết: $tietBD - $tietKT"),
                      rowInfo(Icons.meeting_room, "Phòng: ${lich.maPhongHoc}"),
                      rowInfo(Icons.calendar_today,
                          "Từ ${_fmtDate(lich.ngayBatDau)} đến ${_fmtDate(lich.ngayKetThuc)}"),
                    ],
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(context), child: const Text("Đóng")),
                  ],
                ),
              );
            },
            leading: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text("Tiết", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black54)),
                Text("$tietBD-$tietKT", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              ],
            ),
            title: Text(lich.tenMonHoc, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
            subtitle: Text("Phòng: ${lich.maPhongHoc}\nLớp HP: ${lich.maLopHocPhan}"),
            trailing: const Icon(Icons.chevron_right),
          );

          return Column(
            children: [
              tile,
              if (i != list.length - 1)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: dashedDivider(), // 🔹 đường đứt giữa các lớp
                ),
            ],
          );
        }),
      ],
    );
  }

  Widget rowInfo(IconData icon, String text) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(child: Text(text, style: const TextStyle(fontSize: 15))),
        ],
      ),
    );
  }

  Widget dashedDivider() {
    return LayoutBuilder(
      builder: (context, constraints) {
        final dashWidth = 5.0;
        final dashSpace = 4.0;
        final dashCount = (constraints.maxWidth / (dashWidth + dashSpace)).floor();
        return Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: List.generate(dashCount, (_) {
            return SizedBox(
              width: dashWidth,
              height: 1,
              child: DecoratedBox(
                decoration: BoxDecoration(color: Colors.grey[400]),
              ),
            );
          }),
        );
      },
    );
  }
}

extension IterableExtension<E> on Iterable<E> {
  Iterable<T> mapIndexed<T>(T Function(int index, E element) f) {
    int i = 0;
    return map((e) => f(i++, e));
  }
}
