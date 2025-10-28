import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import '../../config.dart';
import '../../models/SinhVienViewModel/LopHocPhanViewModel.dart';
import '../../services/network.dart';
import 'ChatNhom.dart';

class GroupChatListScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const GroupChatListScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<GroupChatListScreen> createState() => _GroupChatListScreenState();
}

class _GroupChatListScreenState extends State<GroupChatListScreen> {
  late Future<List<MonHoc>> _futureMonHoc;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    final mssv  = widget.userData['mssv'] ?? '';
    final token = widget.userData['accessToken'] ?? '';
    _futureMonHoc = _fetchMonHocFlatted(mssv, token);
  }

  Future<List<MonHoc>> _fetchMonHocFlatted(String mssv, String token) async {
    final url = '${AppConfig.apiBaseUrl}/api/lophocphansinhvien/$mssv';
    final res = await dio.get(
      url,
      options: Options(
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        sendTimeout: const Duration(seconds: 10),
        receiveTimeout: const Duration(seconds: 10),
      ),
    );
    if (res.statusCode != 200) {
      throw Exception('Lỗi API: ${res.statusCode}');
    }
    final parsed = LopHocPhanResponse.fromJson(res.data); // bạn đã có model này
    // Gộp tất cả MonHoc của các học kỳ, bỏ những lớp thiếu mã LHP
    final all = <MonHoc>[];
    for (final hk in parsed.data) {
      for (final m in hk.danhSachMon) {
        if ((m.maLopHocPhan ?? '').isNotEmpty) all.add(m);
      }
    }
    return all;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Nhóm chat lớp học phần',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
            child: TextField(
              decoration: const InputDecoration(
                hintText: 'Tìm theo tên môn / mã lớp...',
                prefixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
                isDense: true,
              ),
              onChanged: (v) => setState(() => _keyword = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<MonHoc>>(
              future: _futureMonHoc,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return Center(child: Text('Lỗi: ${snap.error}', style: const TextStyle(color: Colors.red)));
                }
                final list = snap.data ?? [];
                final filtered = _keyword.isEmpty
                    ? list
                    : list.where((m) {
                  final s = '${m.tenMonHoc} ${m.maMonHoc} ${m.maLopHocPhan}'.toLowerCase();
                  return s.contains(_keyword);
                }).toList();

                if (filtered.isEmpty) {
                  return const Center(child: Text('Không có nhóm chat nào.'));
                }

                return ListView.separated(
                  padding: const EdgeInsets.all(12),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, i) {
                    final mon = filtered[i];
                    return Card(
                      color: Colors.white,
                      surfaceTintColor: Colors.transparent,
                      elevation: 1,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      child: ListTile(
                        leading: const CircleAvatar(
                          child: Icon(Icons.forum),
                          backgroundColor: Colors.white,
                        ),
                        title: Text(mon.tenMonHoc ?? 'Môn học'),
                        subtitle: Text('Mã LHP: ${mon.maLopHocPhan}'),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ClassChatPage(
                                maLopHocPhan: mon.maLopHocPhan!,
                                accessToken: widget.userData['accessToken'] ?? '',
                                tenMonHoc: mon.tenMonHoc,
                              ),
                            ),
                          );
                        },
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
