import 'dart:convert';
import 'package:bluenet/screens/student/ChatNhom.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../config.dart';
import '../../models/SinhVienViewModel/DiemDanhViewModel.dart';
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

  // ====== Thông báo (cache-only) ======
  late Future<List<Map<String, dynamic>>> _futureThongBao; // đọc từ SharedPreferences
  bool _showAllThongBao = false; // show 10 trước, bấm xem tất cả để mở rộng
  String? _userId; // key để đọc cache noti_cache_<userId>

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    final mssv = widget.userData['mssv'];
    final token = widget.userData['accessToken'] ?? widget.userData['token'] ?? widget.userData['access_token'] ?? '';
    _futureDiemDanh = fetchDiemDanhData(mssv, token, widget.lopHocPhanId);

    // chuẩn bị userId để đọc cache noti
    _userId = _extractUserIdFromUserData(widget.userData);
    _futureThongBao = _loadThongBaoCacheFiltered(); // đọc cache + filter theo maLopHocPhan
  }

  // ====== API điểm danh ======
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

  // ====== Helpers (thời gian) ======
  String formatVNDateTime(DateTime dt) => DateFormat('HH:mm dd/MM/yyyy').format(dt);
  String formatVNDate(DateTime dt) => DateFormat('dd/MM/yyyy').format(dt);

  // ====== Helpers (thông báo cache-only) ======
  String? _extractUserIdFromUserData(Map<String, dynamic> user) {
    // ưu tiên userId có sẵn
    final u = user['userId'];
    if (u != null && u.toString().isNotEmpty) return u.toString();

    // fallback: parse từ accessToken JWT
    final token = (user['accessToken'] ?? user['token'] ?? user['access_token'] ?? '').toString();
    if (token.isEmpty) return null;
    try {
      var t = token.trim();
      if (t.startsWith('Bearer ')) t = t.substring(7);
      final parts = t.split('.');
      if (parts.length != 3) return null;
      final normalized = base64Url.normalize(parts[1]);
      final payloadStr = utf8.decode(base64Url.decode(normalized));
      final payload = json.decode(payloadStr) as Map<String, dynamic>;
      final id = payload['userId']?.toString();
      return (id != null && id.isNotEmpty) ? id : null;
    } catch (_) {
      return null;
    }
  }

  DateTime? _parseToDate(dynamic time) {
    try {
      if (time == null) return null;
      if (time is int) {
        final ms = time < 1000000000000 ? time * 1000 : time; // seconds -> ms
        return DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
      }
      if (time is String) {
        final asInt = int.tryParse(time);
        if (asInt != null) {
          final ms = asInt < 1000000000000 ? asInt * 1000 : asInt;
          return DateTime.fromMillisecondsSinceEpoch(ms).toLocal();
        }
        return DateTime.parse(time).toLocal();
      }
    } catch (_) {}
    return null;
  }

  String _formatFull(DateTime dt) {
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    final dd = dt.day.toString().padLeft(2, '0');
    final MM = dt.month.toString().padLeft(2, '0');
    final yyyy = dt.year.toString();
    return '$hh:$mm $dd/$MM/$yyyy';
  }

  String _formatTimeRelative(dynamic time) {
    final dt = _parseToDate(time);
    if (dt == null) return '';
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.isNegative) return _formatFull(dt);

    if (diff.inMinutes < 1) return 'vừa xong';
    if (diff.inHours < 1) return '${diff.inMinutes} phút trước';
    if (diff.inHours < 24) return '${diff.inHours} tiếng trước';
    if (diff.inDays <= 3) return '${diff.inDays} ngày trước';
    return _formatFull(dt);
  }

  Future<List<Map<String, dynamic>>> _loadThongBaoCacheFiltered() async {
    if (_userId == null || _userId!.isEmpty) return [];
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString('noti_cache_${_userId!}');
      if (s == null || s.isEmpty) return [];

      final decoded = jsonDecode(s);
      if (decoded is! List) return [];

      // chuẩn hoá list<Map> + filter theo đúng mã lớp học phần hiện tại
      final list = decoded
          .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
          .where((m) => (m['maLopHocPhan'] ?? '') == widget.maLopHocPhan)
          .toList();

      // sort time desc
      list.sort((a, b) {
        final adt = _parseToDate(a['time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bdt = _parseToDate(b['time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
        return bdt.compareTo(adt);
      });

      return list;
    } catch (_) {
      return [];
    }
  }

  Future<void> _refreshThongBao() async {
    // cache-only: chỉ đọc lại cache
    setState(() {
      _futureThongBao = _loadThongBaoCacheFiltered();
    });
    await _futureThongBao;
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
            headers: {'User-Agent': 'BlueNetApp/1.0 (contact: example@email.com)'},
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

  // ====== UI ======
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
          _buildThongBaoTab(),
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
                  'assets/images/no-data.png',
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
              const Text('Buổi học'),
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

  // ====== Tab: Thông báo (cache-only, đúng mã LHP) ======
  Widget _buildThongBaoTab() {
    return FutureBuilder<List<Map<String, dynamic>>>(
      future: _futureThongBao,
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }

        final items = snap.data ?? [];
        if (items.isEmpty) {
          return RefreshIndicator(
            onRefresh: _refreshThongBao,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              children: const [
                SizedBox(height: 160),
                Center(child: Text('Chưa có thông báo nào cho lớp này')),
                SizedBox(height: 300),
              ],
            ),
          );
        }

        final displayed = _showAllThongBao
            ? items
            : (items.length > 10 ? items.sublist(0, 10) : items);
        final needMore = !_showAllThongBao && items.length > displayed.length;

        return RefreshIndicator(
          onRefresh: _refreshThongBao,
          child: ListView.builder(
            physics: const AlwaysScrollableScrollPhysics(),
            itemCount: displayed.length + (needMore ? 1 : 0),
            itemBuilder: (context, index) {
              if (needMore && index == displayed.length) {
                final remain = items.length - displayed.length;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Center(
                    child: TextButton.icon(
                      onPressed: () => setState(() => _showAllThongBao = true),
                      icon: const Icon(Icons.expand_more),
                      label: Text('Xem tất cả (+$remain)'),
                    ),
                  ),
                );
              }

              final tb = displayed[index];

              return Card(
                color: Colors.white,
                surfaceTintColor: Colors.transparent,
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
                child: ListTile(
                  leading: CircleAvatar(
                    radius: 20,
                    backgroundColor: Colors.indigo.withOpacity(0.08),
                    child: const Icon(Icons.notifications_rounded, color: Colors.indigo, size: 18),
                  ),
                  title: Text(
                    (tb['title'] ?? '').toString(),
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  subtitle: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Môn: ${tb['tenMonHoc'] ?? ''} (${tb['maLopHocPhan'] ?? ''})',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                      ),
                      Text(
                        'Từ: ${tb['senderName'] ?? 'Hệ thống'}   ${_formatTimeRelative(tb['time'])}',
                        style: const TextStyle(fontSize: 12, color: Colors.black54),
                      ),
                    ],
                  ),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: Text((tb['title'] ?? 'Chi tiết thông báo').toString()),
                        content: Text((tb['content'] ?? 'Không có nội dung').toString()),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Đóng'),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              );
            },
          ),
        );
      },
    );
  }
}
