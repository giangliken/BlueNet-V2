import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config.dart';
import '../../models/GiangVienViewModel/LopHocPhanGVViewModel.dart';
import '../../services/network.dart';
import 'DanhSachBuoiDiemDanh.dart';

class HienThiLopGiangDay extends StatefulWidget {
  final Map<String, dynamic> userData;

  const HienThiLopGiangDay({Key? key, required this.userData}) : super(key: key);

  @override
  State<HienThiLopGiangDay> createState() => _HienThiLopGiangDayState();
}

String _fmtDate(DateTime d) => DateFormat('dd/MM/yyyy').format(d);

Color _statusColor(String? s) {
  final t = (s ?? '').trim().toLowerCase();
  if (t == 'đang mở' || t == 'đang diễn ra') return Colors.green;
  if (t == 'đã kết thúc') return Colors.grey;
  return Colors.blue;
}

class _HienThiLopGiangDayState extends State<HienThiLopGiangDay> {
  late Future<List<GVHocKyGroup>> _futureGroups;

  @override
  void initState() {
    super.initState();
    final magv = (widget.userData['magv'] ?? widget.userData['mssv'] ?? '').toString();
    final token = (widget.userData['accessToken'] ?? '').toString();
    _futureGroups = _fetchLopHocPhanGV(magv, token);
  }

  Future<List<GVHocKyGroup>> _fetchLopHocPhanGV(String magv, String token) async {
    try {
      String url = '${AppConfig.apiBaseUrl}/api/lophocphan';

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
        final parsed = GVLopHocPhanListResponse.fromJson(res.data as Map<String, dynamic>);
        final groups = [...parsed.data]..sort((a, b) => b.ngayBatDau.compareTo(a.ngayBatDau));
        return groups;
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
      } else if (e.type == DioExceptionType.unknown) {
        throw Exception('Mất mạng hoặc lỗi không xác định');
      } else {
        throw Exception('Lỗi không xác định: ${e.message}');
      }
    } catch (e) {
      throw Exception('Đã xảy ra lỗi: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lớp học phần',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(12.0),
        child: FutureBuilder<List<GVHocKyGroup>>(
          future: _futureGroups,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Text(
                  'Lỗi: ${snapshot.error}',
                  style: const TextStyle(color: Colors.red),
                ),
              );
            }

            final groups = snapshot.data ?? [];
            if (groups.isEmpty) {
              return _emptyState();
            }

            final tabs = <Tab>[
              const Tab(text: 'Tất cả'),
              ...groups.map((g) => Tab(text: g.tenHocKy)).toList(),
            ];

            final views = <Widget>[
              _buildAllTab(groups),
              ...groups.map((g) => _buildHocKyTab(g)).toList(),
            ];

            return DefaultTabController(
              length: tabs.length,
              child: Column(
                children: [
                  TabBar(
                    isScrollable: true,
                    labelColor: Colors.blue,
                    unselectedLabelColor: Colors.black,
                    tabs: tabs,
                  ),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        final magv = (widget.userData['magv'] ?? widget.userData['mssv'] ?? '').toString();
                        final token = (widget.userData['accessToken'] ?? '').toString();
                        setState(() {
                          _futureGroups = _fetchLopHocPhanGV(magv, token);
                        });
                        await _futureGroups;
                      },
                      child: TabBarView(children: views),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Image.asset('assets/images/no-data.png', width: 100),
          const SizedBox(height: 16),
          const Text('Không có lớp phụ trách', style: TextStyle(fontSize: 16, color: Colors.black)),
        ],
      ),
    );
  }

  Widget _buildAllTab(List<GVHocKyGroup> hocKys) {
    return ListView.builder(
      itemCount: hocKys.length,
      itemBuilder: (context, index) {
        final hk = hocKys[index];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (index == 0) const SizedBox(height: 4),
            Center(
              child: Text(
                hk.tenHocKy,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 6),
            ...hk.lopHocPhans.map((mon) => _buildMonHocCard(mon)).toList(),
            if (index != hocKys.length - 1)
              const Divider(color: Color(0xFFE0E0E0), height: 18, thickness: 1),
          ],
        );
      },
    );
  }

  Widget _buildHocKyTab(GVHocKyGroup hk) {
    return ListView(
      children: [
        const SizedBox(height: 10),
        Center(
          child: Text(hk.tenHocKy, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 6),
        ...hk.lopHocPhans.map((mon) => _buildMonHocCard(mon)).toList(),
      ],
    );
  }

  Widget _buildMonHocCard(GVLopHocPhanVM mon) {
    final status = mon.trangThai?.tenTrangThai;
    final c = _statusColor(status);

    return Card(
      color: Colors.white,
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          title: Text(
            '${mon.tenMonHoc} (${mon.maMonHoc})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 4),
              Row(
                children: [
                  Expanded(child: Text('Mã LHP: ${mon.maLopHocPhan}')),
                  Expanded(
                    child: Text('Sĩ số: ${mon.siSoThucTe ?? '-'}', textAlign: TextAlign.right),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                'Thời gian: ${_fmtDate(mon.ngayBatDauLop)} -> ${_fmtDate(mon.ngayKetThucLop)}',
              ),

            ],
          ),
          trailing: const Icon(Icons.chevron_right),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => DanhSachBuoiDiemDanhGV(
                  userData: widget.userData,
                  lopHocPhanId: mon.id,
                  maLopHocPhan: mon.maLopHocPhan,
                ),
              ),
            );
          },

        ),
      ),
    );
  }
}
