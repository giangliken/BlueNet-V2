import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

import '../../config.dart';
import '../../services/network.dart';
import 'NhomChat.dart';

class TeacherClassListScreen extends StatefulWidget {
  final Map<String, dynamic> userData; // cần accessToken
  const TeacherClassListScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<TeacherClassListScreen> createState() => _TeacherClassListScreenState();
}

class _TeacherClassListScreenState extends State<TeacherClassListScreen> {
  late Future<List<_HocKyGroup>> _futureGroups;
  String _keyword = '';

  @override
  void initState() {
    super.initState();
    final token = (widget.userData['accessToken'] ?? '').toString();
    _futureGroups = _fetchGroups(token);
  }

  // ---- helpers read JSON (case-insensitive) ----
  String _camel(String k) => k.isEmpty ? k : k[0].toLowerCase() + k.substring(1);
  T? _pick<T>(Map src, String k) {
    if (src.containsKey(k)) return src[k] as T?;
    final c = _camel(k);
    if (src.containsKey(c)) return src[c] as T?;
    return null;
  }
  String _pickS(Map src, String k, {String? or}) => (_pick(src, k) ?? or ?? '').toString();
  int _pickI(Map src, String k, {int or = 0}) {
    final v = _pick(src, k);
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? or;
    return or;
  }
  DateTime? _pickDate(Map src, String k) {
    final v = _pick(src, k);
    if (v == null) return null;
    return DateTime.tryParse(v.toString());
  }
  String? _pickTrangThaiText(Map src) {
    final obj = _pick(src, 'TrangThai') ?? _pick(src, 'trangThai');
    if (obj is Map) {
      return (obj['TenTrangThai'] ?? obj['tenTrangThai'])?.toString();
    }
    if (obj is String) return obj;
    return null;
  }

  Future<List<_HocKyGroup>> _fetchGroups(String token) async {
    try {
      final res = await dio.get(
        '${AppConfig.apiBaseUrl}/api/lophocphan',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          sendTimeout: const Duration(seconds: 15),
          receiveTimeout: const Duration(seconds: 15),
        ),
      );
      if (res.statusCode == 401) throw 'Bạn cần đăng nhập lại (401).';
      if (res.statusCode != 200) throw 'Lỗi API (${res.statusCode}).';

      final list = (res.data?['data'] as List?) ?? [];
      final groups = <_HocKyGroup>[];

      for (final raw in list) {
        final g = Map<String, dynamic>.from(raw as Map);
        final itemsRaw = (_pick<List>(g, 'LopHocPhans') ??
            _pick<List>(g, 'lopHocPhans') ?? const <dynamic>[]) as List;

        final items = <_LopItem>[];
        for (final it in itemsRaw) {
          final m = Map<String, dynamic>.from(it as Map);
          items.add(_LopItem(
            id: _pickI(m, 'Id'),
            maLopHocPhan: _pickS(m, 'MaLopHocPhan'),
            tenLopHocPhan: _pickS(m, 'TenLopHocPhan'),
            maMonHoc: _pickS(m, 'MaMonHoc'),
            tenMonHoc: _pickS(m, 'TenMonHoc'),
            siSo: _pickI(m, 'SiSoThucTe'),
            trangThaiText: _pickTrangThaiText(m) ?? _pickS(m, 'TrangThai', or: ''),
            ngayBatDauLop: _pickDate(m, 'NgayBatDauLop'),
            ngayKetThucLop: _pickDate(m, 'NgayKetThucLop'),
          ));
        }
        items.sort((a, b) => a.maLopHocPhan.compareTo(b.maLopHocPhan));
        groups.add(_HocKyGroup(tenHocKy: '', ngayBatDau: null, items: items));
      }

      // debug
      // ignore: avoid_print
      print('GV/List fetched: groups=${groups.length}');
      return groups;
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      final dataStr = () {
        try { return jsonEncode(e.response?.data); } catch (_) { return e.response?.data?.toString() ?? ''; }
      }();
      final base = 'Lỗi gọi API (${code ?? 'no-code'})';
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.receiveTimeout ||
          e.type == DioExceptionType.sendTimeout) {
        throw '$base: Timeout. Vui lòng thử lại.';
      }
      if (e.type == DioExceptionType.badResponse) throw '$base: $dataStr';
      throw '$base: ${e.message ?? 'Unknown'}';
    }
  }

  Future<void> _refresh() async {
    setState(() {
      _futureGroups = _fetchGroups((widget.userData['accessToken'] ?? '').toString());
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorPrimary = Theme.of(context).colorScheme.primary;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Nhóm chat lớp học phần', style: TextStyle(fontWeight: FontWeight.w700)),
        elevation: 0,
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          // ô search như ảnh
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
            child: TextField(
              decoration: InputDecoration(
                hintText: 'Tìm theo tên môn / mã lớp...',
                prefixIcon: const Icon(Icons.search),
                isDense: true,
                contentPadding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              ),
              onChanged: (v) => setState(() => _keyword = v.trim().toLowerCase()),
            ),
          ),
          Expanded(
            child: FutureBuilder<List<_HocKyGroup>>(
              future: _futureGroups,
              builder: (context, snap) {
                if (snap.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (snap.hasError) {
                  return _ErrorView(message: snap.error.toString(), onRetry: _refresh);
                }

                final groups = snap.data ?? [];
                // flatten toàn bộ lớp để hiển thị đúng layout đơn giản
                final all = <_LopItem>[];
                for (final g in groups) { all.addAll(g.items); }

                final items = _keyword.isEmpty
                    ? all
                    : all.where((m) {
                  final q = '${m.tenMonHoc} ${m.tenLopHocPhan} ${m.maMonHoc} ${m.maLopHocPhan}'.toLowerCase();
                  return q.contains(_keyword);
                }).toList();

                if (items.isEmpty) {
                  return const _EmptyView(text: 'Không có lớp nào.');
                }

                return RefreshIndicator(
                  onRefresh: _refresh,
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
                    itemCount: items.length,
                    itemBuilder: (_, i) {
                      final m = items[i];
                      return Card(
                        elevation: 0.6,
                        margin: const EdgeInsets.symmetric(vertical: 6),
                        color: Colors.white,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        child: InkWell(
                          borderRadius: BorderRadius.circular(16),
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) => TeacherClassChatPage(
                                  maLopHocPhan: m.maLopHocPhan,
                                  accessToken: (widget.userData['accessToken'] ?? '').toString(),
                                  tenMonHoc: m.tenMonHoc.isNotEmpty ? m.tenMonHoc : m.tenLopHocPhan,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                            child: Row(
                              children: [
                                // icon chat “hộp” như ảnh
                                Container(
                                  width: 42,
                                  height: 42,
                                  decoration: BoxDecoration(
                                    color: colorPrimary.withOpacity(.08),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(Icons.forum, color: colorPrimary, size: 22),
                                ),
                                const SizedBox(width: 12),
                                // title + subtitle
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        m.tenMonHoc.isNotEmpty ? m.tenMonHoc : (m.tenLopHocPhan.isNotEmpty ? m.tenLopHocPhan : 'Môn học'),
                                        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'Mã LHP: ${m.maLopHocPhan}',
                                        style: const TextStyle(fontSize: 13, color: Colors.black54),
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(width: 8),
                                const Icon(Icons.chevron_right, color: Colors.black54),
                              ],
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

// ===== models nội bộ =====
class _HocKyGroup {
  final String tenHocKy;
  final DateTime? ngayBatDau;
  final List<_LopItem> items;
  _HocKyGroup({required this.tenHocKy, required this.ngayBatDau, required this.items});
}

class _LopItem {
  final int id;
  final String maLopHocPhan;
  final String tenLopHocPhan;
  final String maMonHoc;
  final String tenMonHoc;
  final int siSo;
  final String? trangThaiText;
  final DateTime? ngayBatDauLop;
  final DateTime? ngayKetThucLop;
  _LopItem({
    required this.id,
    required this.maLopHocPhan,
    required this.tenLopHocPhan,
    required this.maMonHoc,
    required this.tenMonHoc,
    required this.siSo,
    required this.trangThaiText,
    required this.ngayBatDauLop,
    required this.ngayKetThucLop,
  });
}

class _EmptyView extends StatelessWidget {
  final String text;
  const _EmptyView({super.key, required this.text});
  @override
  Widget build(BuildContext context) {
    return Center(child: Text(text, style: const TextStyle(color: Colors.black54)));
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  const _ErrorView({super.key, required this.message, required this.onRetry});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.error_outline, color: Colors.red, size: 36),
          const SizedBox(height: 12),
          Text(message, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
          const SizedBox(height: 12),
          ElevatedButton.icon(onPressed: onRetry, icon: const Icon(Icons.refresh), label: const Text('Thử lại')),
        ]),
      ),
    );
  }
}
