import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config.dart';
import '../../models/SinhVienViewModel/LichThiViewModel.dart';
import '../../services/network.dart';

class LichThiTab extends StatefulWidget {
  final Map<String, dynamic> userData;

  const LichThiTab({Key? key, required this.userData}) : super(key: key);

  @override
  State<LichThiTab> createState() => _LichThiTabState();
}

//Hàm lấy thứ dựa vào ngày
String getThuVN(DateTime d) {
  const thu = [
    "Chủ nhật", "Thứ 2", "Thứ 3", "Thứ 4", "Thứ 5", "Thứ 6", "Thứ 7"
  ];
  return thu[d.weekday % 7];
}


//Hàm chuẩn hóa giờ
String formatTimeVN(String? gio) {
  if (gio == null || gio.isEmpty) return "";
  final parts = gio.split(":");
  if (parts.length < 2) return gio;
  return "${parts[0]}:${parts[1]}";
}

//Hàm chuẩn hóa ngày
String formatDateVN(String iso) {
  if (iso.isEmpty) return "";
  try {
    final dt = DateTime.parse(iso);
    return "${getThuVN(dt)}, ${DateFormat('dd/MM/yyyy').format(dt)}";
  } catch (e) {
    return iso;
  }
}

//Hàm tính toán số phút dựa vào giờ bắt đầu và giờ kết thúc
int calcSoPhut(String start, String end) {
  try {
    final s = start.split(":");
    final e = end.split(":");
    final startM = int.parse(s[0]) * 60 + int.parse(s[1]);
    final endM = int.parse(e[0]) * 60 + int.parse(e[1]);
    return endM - startM;
  } catch (_) {
    return 0;
  }
}

//Hàm lấy lịch thi dựa vào MSSV
Future<List<LichThiHocKy>> fetchLichThiByMSSV(
    String mssv,
    String accessToken,
    ) async {
  try {
    String url = '${AppConfig.apiBaseUrl}/api/lichthisinhvien/$mssv';
    final response = await dio.get(
      url,
      options: Options(
        headers: {
          'Authorization': 'Bearer $accessToken',
          'Content-Type': 'application/json',
        },
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );

    if (response.statusCode == 200) {
      final lichThiResponse = LichThiResponse.fromJson(response.data);
      return lichThiResponse.data;
    } else {
      throw Exception('Failed to load lịch thi: ${response.statusCode}\n${response.data}');
    }
  } on DioException catch (e) {
    if (e.response?.statusCode == 404) {
      return [];
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      throw Exception('Timeout! Server không phản hồi (timeout 10s)');
    } else if (e.type == DioExceptionType.badResponse) {
      throw Exception('Server trả về lỗi: ${e.response?.statusCode}\n${e.response?.data}');
    } else if (e.type == DioExceptionType.unknown) {
      throw Exception('Lỗi mạng hoặc không xác định (network error)');
    } else {
      throw Exception('Lỗi không xác định: ${e.message}');
    }
  } catch (e) {
    throw Exception('Đã xảy ra lỗi: $e');
  }
}


class _LichThiTabState extends State<LichThiTab> {
  late Future<List<LichThiHocKy>> _futureLichThi;

  @override
  void initState() {
    super.initState();
    String mssv = widget.userData['mssv'] ?? '';
    String token = widget.userData['accessToken'] ?? '';
    _futureLichThi = fetchLichThiByMSSV(mssv, token);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lịch thi',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: FutureBuilder<List<LichThiHocKy>>(
          future: _futureLichThi,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              final errorMsg = snapshot.error.toString();
              if (errorMsg.contains("404") && errorMsg.contains("Không tìm thấy lịch thi")) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Image.asset(
                        'assets/images/no-data.png',
                        width: 100,
                      ),
                      const SizedBox(height: 16),
                      const Text(
                        'Bạn không có lịch thi trong kỳ này',
                        style: TextStyle(fontSize: 16, color: Colors.black),
                      ), const Text(
                        'Thường xuyên xem thông báo của Phòng Đạo tạo nhé!',
                        style: TextStyle(fontSize: 10, color: Colors.black),
                      ),
                    ],
                  ),
                );
              }
              return Center(
                child: Text(
                  'Lỗi: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }
            if (!snapshot.hasData || snapshot.data!.isEmpty) {
              // Dù là lần load đầu hay vừa kéo làm mới, cứ empty thì hiện giao diện đẹp
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Image.asset(
                      'assets/images/no-data.png',
                      width: 100,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Bạn không có lịch thi trong kỳ này',
                      style: TextStyle(fontSize: 16, color: Colors.black),
                    ), const Text(
                      'Thường xuyên xem thông báo của Phòng Đạo tạo nhé!',
                      style: TextStyle(fontSize: 10, color: Colors.black),
                    ),
                  ],
                ),
              );
            }

            final data = snapshot.data!;
            final now = DateTime.now();

            return RefreshIndicator(
                onRefresh: () async {
                  setState(() {
                    String mssv = widget.userData['mssv'] ?? '';
                    String token = widget.userData['accessToken'] ?? '';
                    _futureLichThi = fetchLichThiByMSSV(mssv, token);
                  });
                  await _futureLichThi;
                },
              child: ListView.builder(
                itemCount: data.length,
                itemBuilder: (context, i) {
                  final hocKy = data[i];

                  final lichThisHienThi = hocKy.lichThis.where((lichThi) {
                    if (lichThi.ngayThi.isEmpty) return false;
                    final date = DateTime.tryParse(lichThi.ngayThi);
                    if (date == null) return false;
                    return date.isAfter(now) ||
                        date.isAtSameMomentAs(DateTime(now.year, now.month, now.day)) ||
                        now.difference(date).inDays <= 15 && date.isBefore(now);
                  }).toList();

                  if (lichThisHienThi.isEmpty) return SizedBox();

                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(top: 10, bottom: 6, left: 4),
                        child: Center(
                          child: Text(
                            hocKy.tenHocKy,
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        )
                      ),
                      ...lichThisHienThi.asMap().entries.map((entry) {
                        final idx = entry.key;
                        final lichThi = entry.value;
                        final thuNgay = formatDateVN(lichThi.ngayThi);
                        final gioBatDau = formatTimeVN(lichThi.gioBatDauThi);
                        final phong = lichThi.maPhongHoc;
                        final soPhut = calcSoPhut(lichThi.gioBatDauThi, lichThi.gioKetThucThi);

                        return Column(
                          children: [
                            Card(
                              color: Colors.white,
                              margin: const EdgeInsets.symmetric(vertical: 8),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              elevation: 0,
                              child: Padding(
                                padding: const EdgeInsets.all(14),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      '$thuNgay - $gioBatDau',
                                      style: const TextStyle(
                                        color: Colors.red,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 16,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      lichThi.tenMonHoc,
                                      style: const TextStyle(
                                          fontSize: 15, fontWeight: FontWeight.bold, color: Colors.black),
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Hình thức: ${lichThi.hinhThucThi}',
                                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                                            textAlign: TextAlign.left,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'Phòng thi: ${phong}',
                                            style: const TextStyle(fontSize: 14, color: Colors.black87),
                                            textAlign: TextAlign.right,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            'Mã môn học: ${lichThi.maMonHoc}',
                                            style: const TextStyle(fontSize: 13, color: Colors.black87),
                                            textAlign: TextAlign.left,
                                          ),
                                        ),
                                        Expanded(
                                          child: Text(
                                            'Thời gian thi: ${soPhut > 0 ? '$soPhut phút' : ''}',
                                            style: const TextStyle(fontSize: 13, color: Colors.black87),
                                            textAlign: TextAlign.right,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                            if (idx != lichThisHienThi.length - 1)
                              const Divider(
                                color: Color(0xFFE0E0E0),
                                height: 1,
                                thickness: 1,
                                indent: 8,
                                endIndent: 8,
                              ),
                          ],
                        );
                      }).toList(),

                    ],
                  );
                },
              ),
            );
          },
        ),
      ),
    );
  }
}
