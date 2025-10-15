import 'package:bluenet/screens/student/ChatNhom.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../config.dart';
import '../../models/DiemDanhViewModel.dart';
import '../../services/network.dart';

class BuoiDiemDanhScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final int lopHocPhanId;
  final String tenMonHoc;
  final String maLopHocPhan;

  const BuoiDiemDanhScreen({
    Key? key,
    required this.userData,
    required this.lopHocPhanId,
    required this.tenMonHoc,
    required this.maLopHocPhan,
  }) : super(key: key);

  @override
  State<BuoiDiemDanhScreen> createState() => _BuoiDiemDanhScreenState();
}

class _BuoiDiemDanhScreenState extends State<BuoiDiemDanhScreen> with SingleTickerProviderStateMixin {
  late Future<List<DiemDanh>> _futureDiemDanh;
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    final mssv = widget.userData['mssv'];
    final token = widget.userData['accessToken'];
    _futureDiemDanh = fetchDiemDanhData(mssv, token, widget.lopHocPhanId);
  }

  Future<List<DiemDanh>> fetchDiemDanhData(String mssv, String token, int lopHocPhanId) async {
    final url = '${AppConfig.apiBaseUrl}/api/lophocphansinhvien/$mssv/lop/$lopHocPhanId/diemdanh';

    final response = await dio.get(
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

    if (response.statusCode == 200) {
      final parsed = DiemDanhResponse.fromJson(response.data);
      return parsed.data;
    } else {
      throw Exception('API lỗi: ${response.statusCode}');
    }
  }

  String formatVNDateTime(DateTime dt) {
    return DateFormat('HH:mm dd/MM/yyyy').format(dt);
  }

  String formatVNDate(DateTime dt) {
    return DateFormat('dd/MM/yyyy').format(dt);
  }

  void showDetailModal(DiemDanh dd) async {
    String address = 'Đang lấy địa chỉ...';

    if (dd.latitude != null && dd.longitude != null) {
      try {
        final response = await dio.get(
          'https://nominatim.openstreetmap.org/reverse',
          queryParameters: {
            'lat': dd.latitude,
            'lon': dd.longitude,
            'format': 'json',
          },
          options: Options(
            headers: {'User-Agent': 'BlueNetApp/1.0 (contact: example@email.com)'}, // 🔹 Nominatim yêu cầu header này
          ),
        );

        if (response.statusCode == 200 && response.data['display_name'] != null) {
          address = response.data['display_name'];
        } else {
          address = 'Không xác định địa chỉ';
        }
      } catch (e) {
        address = 'Lỗi khi lấy địa chỉ';
      }
    } else {
      address = 'Không có thông tin vị trí';
    }

    // Hiển thị modal
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        return Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Chi tiết điểm danh',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 12),
              _buildDetailRow('Phương thức', dd.ghiChuChiTiet ?? 'Không có'),
              _buildDetailRow('Thời gian',
                  dd.thoiGian != null ? formatVNDateTime(dd.thoiGian!) : 'Không rõ'),
              _buildDetailRow('Vị trí', address),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }


  Widget _buildDetailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 120, child: Text('$label:', style: const TextStyle(fontWeight: FontWeight.bold))),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: Text(
          '${widget.tenMonHoc}',
          style: const TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
        actions: [
          IconButton(
            tooltip: 'Nhóm chat lớp học phần',
            icon: const Icon(Icons.chat_bubble_outline, color: Colors.blue),
            onPressed: () {
              final token = (widget.userData['accessToken']
                  ?? widget.userData['token']
                  ?? widget.userData['access_token']
                  ?? '') as String;

              if (widget.maLopHocPhan.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Thiếu mã lớp (maLopHocPhan)')),
                );
                return;
              }

              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ClassChatPage(
                    maLopHocPhan: widget.maLopHocPhan,
                    accessToken: token,
                    tenMonHoc: widget.tenMonHoc,
                  ),
                ),
              );
            },
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          tabs: const [
            Tab(text: 'Điểm danh'),
            Tab(text: 'Thông báo'),
          ],
          labelColor: Colors.blue,
          unselectedLabelColor: Colors.grey,
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildDiemDanhTab(),
          const Center(child: Text('Chưa có thông báo nào')),
        ],
      ),
    );
  }

  Widget _buildDiemDanhTab() {
    return FutureBuilder<List<DiemDanh>>(
      future: _futureDiemDanh,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snapshot.hasError) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/no-data.png',
                  width: 120,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Không thể tải dữ liệu điểm danh',
                  style: TextStyle(fontSize: 16, color: Colors.black),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  '${snapshot.error}',
                  style: const TextStyle(fontSize: 12, color: Colors.redAccent),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }


        final list = snapshot.data!;
        if (list.isEmpty) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Image.asset(
                  'assets/images/no-data.png', // đảm bảo bạn có ảnh này trong thư mục assets
                  width: 120,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Lớp học phần này chưa có buổi điểm danh nào.',
                  style: TextStyle(fontSize: 16, color: Colors.black),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                const Text(
                  'Hãy theo dõi để cập nhật thông tin mới nhất!',
                  style: TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ],
            ),
          );
        }


        final tongSo = list.length;
        final vangSo = list.where((e) => e.trangThai == 'Vắng mặt').length;

        return Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text.rich(
                TextSpan(
                  children: [
                    const TextSpan(
                      text: 'Tổng số buổi: ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: '$tongSo',
                      style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black),
                    ),
                    const TextSpan(
                      text: ' | Vắng: ',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    TextSpan(
                      text: '$vangSo',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: vangSo >= 0 ? Colors.red : Colors.black,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              Text('Buổi học'),
              Expanded(
                child: ListView.builder(
                  itemCount: list.length,
                  itemBuilder: (context, i) {
                    final dd = list[i];
                    final time = dd.thoiGian != null ? DateFormat('HH:mm').format(dd.thoiGian!) : '';

                    return Card(
                      color: Colors.white,
                      margin: const EdgeInsets.symmetric(vertical: 6),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 1,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Ngày và trạng thái
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  'Ngày: ${formatVNDate(dd.ngay)}',
                                  style: const TextStyle(fontWeight: FontWeight.bold),
                                ),
                                Chip(
                                  label: Text(
                                    dd.trangThai,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.bold,
                                      color: dd.trangThai == 'Có mặt' ? Colors.green : Colors.red,
                                    ),
                                  ),
                                  backgroundColor: Colors.green[50],
                                  shape: StadiumBorder(
                                    side: BorderSide(
                                      color: dd.trangThai == 'Có mặt' ? Colors.green : Colors.red,
                                    ),
                                  ),
                                ),

                              ],
                            ),
                            // Thời gian và Xem chi tiết
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Tiết: $time', style: const TextStyle(color: Colors.grey)),
                                TextButton(
                                  onPressed: () => showDetailModal(dd),
                                  child: const Text('Xem chi tiết »'),
                                )
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),

            ],
          ),
        );
      },
    );
  }
}
