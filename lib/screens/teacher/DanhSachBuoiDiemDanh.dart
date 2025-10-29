import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config.dart';
import '../../models/GiangVienViewModel/LopHocPhanGVViewModel.dart';
import '../../services/network.dart';
import 'DiemDanh.dart';
import 'ThongBao.dart';

class DanhSachBuoiDiemDanhGV extends StatefulWidget {
  final Map<String, dynamic> userData;
  final int lopHocPhanId;
  final String maLopHocPhan;

  const DanhSachBuoiDiemDanhGV({
    Key? key,
    required this.userData,
    required this.lopHocPhanId,
    required this.maLopHocPhan,
  }) : super(key: key);

  @override
  State<DanhSachBuoiDiemDanhGV> createState() => _DanhSachBuoiDiemDanhGVState();
}

class _DanhSachBuoiDiemDanhGVState extends State<DanhSachBuoiDiemDanhGV> {
  late Future<List<GVBuoiDiemDanhVM>> _futureSessions;

  @override
  void initState() {
    super.initState();
    _futureSessions = _fetchSessions();
  }

  String _fmt(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

  Future<List<GVBuoiDiemDanhVM>> _fetchSessions() async {
    final token = (widget.userData['accessToken'] ?? '').toString();
    try {
      final url = '${AppConfig.apiBaseUrl}/api/lophocphan/${widget.lopHocPhanId}/buoidiemdanh';
      final res = await dio.get(
        url,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (res.statusCode == 200) {
        final parsed = GVBuoiDiemDanhListResponse.fromJson(res.data as Map<String, dynamic>);
        // Group theo ngày + đánh số "Lần" theo thứ tự tăng trong ngày nếu muốn hiển thị
        return parsed.data;
      } else {
        throw Exception('Lỗi API: ${res.statusCode}\n${res.data}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return [];
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Timeout! Server không phản hồi (10s)');
      } else if (e.type == DioExceptionType.badResponse) {
        throw Exception('Server trả lỗi: ${e.response?.statusCode}');
      } else {
        throw Exception('Mất mạng hoặc lỗi không xác định');
      }
    } catch (e) {
      throw Exception('Đã xảy ra lỗi: $e');
    }
  }

  Future<bool> _hasStudents() async {
    final token = (widget.userData['accessToken'] ?? '').toString();
    try {
      final url = '${AppConfig.apiBaseUrl}/api/chitietlophocphan/${widget.maLopHocPhan}';
      final res = await dio.get(
        url,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      if (res.statusCode == 200) {
        final data = (res.data as Map<String, dynamic>)['data'] as Map<String, dynamic>?;
        final svs = (data?['danhSachSinhVien'] as List?) ?? const [];
        return svs.isNotEmpty;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  Future<void> _createSession() async {
    final token = (widget.userData['accessToken'] ?? '').toString();

    // 1) Check lớp có SV không
    final ok = await _hasStudents();
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lớp chưa có danh sách sinh viên. Không thể tạo buổi điểm danh.')),
      );
      return;
    }

    // 2) Gọi API tạo buổi
    try {
      final url = '${AppConfig.apiBaseUrl}/api/lophocphan/${widget.lopHocPhanId}/buoidiemdanh/tao';
      final res = await dio.post(
        url,
        data: {
          'Ngay': DateTime.now().toIso8601String(),
          'ExpireAt': DateTime.now().add(const Duration(minutes: 20)).toIso8601String(),
          'GhiChu': null,
        },
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );

      if (res.statusCode == 200 || res.statusCode == 201) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Tạo buổi điểm danh thành công!')),
        );
        setState(() {
          _futureSessions = _fetchSessions();
        });
      } else {
        throw Exception('API trả mã ${res.statusCode}');
      }
    } on DioException catch (e) {
      final msg = e.response?.data?.toString() ?? e.message ?? 'Lỗi không xác định';
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tạo buổi thất bại: $msg')));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Tạo buổi thất bại: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          'Buổi điểm danh - ${widget.maLopHocPhan}',
          style: const TextStyle(fontSize: 20, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Gửi thông báo lớp này',
            icon: const Icon(Icons.campaign_outlined, color: Colors.black),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ThongBao(
                    userData: widget.userData,
                    defaultMaLopHocPhan: widget.maLopHocPhan, // ✅ preselect lớp
                  ),
                ),
              );
            },
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          setState(() {
            _futureSessions = _fetchSessions();
          });
          await _futureSessions;
        },
        child: FutureBuilder<List<GVBuoiDiemDanhVM>>(
          future: _futureSessions,
          builder: (context, s) {
            if (s.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (s.hasError) {
              return Center(
                child: Text('Lỗi: ${s.error}', style: const TextStyle(color: Colors.red)),
              );
            }

            final list = s.data ?? [];
            if (list.isEmpty) {
              return const Center(child: Text('Chưa có buổi điểm danh nào'));
            }

            // Group theo ngày để hiển thị "Lần 1, Lần 2" trong ngày
            final Map<DateTime, List<GVBuoiDiemDanhVM>> grouped = {};
            for (final b in list) {
              final k = DateTime(b.ngay.year, b.ngay.month, b.ngay.day);
              grouped.putIfAbsent(k, () => []).add(b);
            }
            final keys = grouped.keys.toList()..sort((a, b) => b.compareTo(a));

            return ListView.builder(
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: keys.length,
              itemBuilder: (context, idx) {
                final day = keys[idx];
                final items = grouped[day]!..sort((a, b) => a.createdAt?.compareTo(b.createdAt ?? a.createdAt ?? a.ngay) ?? 0);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (idx != 0)
                      const Divider(height: 18, thickness: 1, color: Color(0xFFE0E0E0)),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                      child: Text(
                        _fmt(day),
                        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.red),
                      ),
                    ),
                    ...items.asMap().entries.map((e) {
                      final lan = e.key + 1;
                      final it = e.value;
                      final subtitle = <String>[
                        if ((it.ghiChu ?? '').isNotEmpty) 'Ghi chú: ${it.ghiChu}',
                        if (it.expireAt != null) 'Hết hạn: ${DateFormat('HH:mm dd/MM').format(it.expireAt!)}',
                      ].join(' • ');

                      return Card(
                        color: Colors.white,
                        margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        elevation: 0,
                        child: ListTile(
                          title: Text('Lần $lan', style: const TextStyle(fontWeight: FontWeight.w600)),
                          subtitle: subtitle.isEmpty ? null : Text(subtitle),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final ok = await _hasStudents();
                            if (!ok) {
                              if (!mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(content: Text('Lớp chưa có sinh viên — không thể điểm danh.')),
                              );
                              return;
                            }
                            // TODO: nếu màn Diemdanh của bạn dùng Firebase sessionId,
                            // bạn có thể ánh xạ it.id -> sessionId tương ứng.
                            // Ở đây minh hoạ push kèm id numeric từ API:
                            print('Id là: ${it.id}' );
                            if (!mounted) return;
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => Diemdanh(sessionID: it.id.toString(),userData: widget.userData,),
                              ),
                            );
                          },
                        ),
                      );
                    }),
                  ],
                );
              },
            );
          },
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createSession,
        backgroundColor: Colors.blue,
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
    );
  }
}
