import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../config.dart';
import '../../models/GiangVienViewModel/LopHocPhanGVViewModel.dart';
import '../../services/network.dart';

class ThongBao extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String? defaultMaLopHocPhan; // mở sẵn với mã LHP đã chọn (optional)

  const ThongBao({
    Key? key,
    required this.userData,
    this.defaultMaLopHocPhan,
  }) : super(key: key);

  @override
  State<ThongBao> createState() => _ThongBaoState();
}

class _ThongBaoState extends State<ThongBao> {
  final _formKey = GlobalKey<FormState>();
  final _titleCtl = TextEditingController();
  final _contentCtl = TextEditingController();
  final _lopCtl = TextEditingController(); // hiển thị lớp đã chọn (readOnly)

  late Future<List<GVLopHocPhanVM>> _futureLops;
  List<GVLopHocPhanVM> _lops = [];
  String? _selectedMaLopHocPhan;
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    _futureLops = _fetchLopHocPhanGV();
    _selectedMaLopHocPhan = widget.defaultMaLopHocPhan;
  }

  @override
  void dispose() {
    _titleCtl.dispose();
    _contentCtl.dispose();
    _lopCtl.dispose();
    super.dispose();
  }

  String _lopDisplay(GVLopHocPhanVM e) =>
      '${e.tenMonHoc} (${e.maMonHoc}) • ${e.maLopHocPhan}';

  Future<List<GVLopHocPhanVM>> _fetchLopHocPhanGV() async {
    final token = (widget.userData['accessToken'] ?? '').toString();
    try {
      final url = '${AppConfig.apiBaseUrl}/api/lophocphan';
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
        final parsed =
        GVLopHocPhanListResponse.fromJson(res.data as Map<String, dynamic>);
        final flat = <GVLopHocPhanVM>[];
        for (final g in parsed.data) {
          flat.addAll(g.lopHocPhans);
        }
        // sort mới nhất lên đầu theo ngayBatDau (nullable-safe)
        flat.sort((a, b) {
          final da = a.ngayBatDau;
          final db = b.ngayBatDau;
          if (da == null && db == null) return 0;
          if (da == null) return 1;
          if (db == null) return -1;
          return db.compareTo(da);
        });
        _lops = flat;

        // nếu default mã tồn tại thì prefill text hiển thị
        if (_selectedMaLopHocPhan != null) {
          final found = _lops.where((e) => e.maLopHocPhan == _selectedMaLopHocPhan).toList();
          if (found.isNotEmpty) {
            // chỉ set text controller, không cần setState
            _lopCtl.text = _lopDisplay(found.first);
          } else {
            _selectedMaLopHocPhan = null;
          }
        }

        return flat;
      } else {
        throw Exception('Lỗi API: ${res.statusCode}\n${res.data}');
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        throw Exception('Phiên đăng nhập hết hạn. Vui lòng đăng nhập lại.');
      }
      if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        throw Exception('Timeout! Server không phản hồi (10s)');
      }
      if (e.type == DioExceptionType.badResponse) {
        throw Exception('Server trả lỗi: ${e.response?.statusCode}');
      }
      throw Exception('Mất mạng hoặc lỗi không xác định');
    } catch (e) {
      throw Exception('Đã xảy ra lỗi: $e');
    }
  }

  Future<GVLopHocPhanVM?> _openLopPicker() async {
    return await showModalBottomSheet<GVLopHocPhanVM>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (ctx) {
        final qCtl = TextEditingController();
        List<GVLopHocPhanVM> filtered = List.of(_lops);

        void applyFilter(String q) {
          final query = q.trim().toLowerCase();
          filtered = _lops.where((e) {
            final haystack =
            '${e.tenMonHoc} ${e.maMonHoc} ${e.maLopHocPhan}'.toLowerCase();
            return haystack.contains(query);
          }).toList();
        }

        return StatefulBuilder(
          builder: (context, setStateBS) {
            return SafeArea(
              child: Padding(
                padding: EdgeInsets.only(
                  left: 16,
                  right: 16,
                  top: 12,
                  bottom: MediaQuery.of(context).viewInsets.bottom + 12,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 12),
                      decoration: BoxDecoration(
                        color: Colors.black26,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    TextField(
                      controller: qCtl,
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: 'Tìm lớp theo tên/mã môn hoặc mã LHP',
                        prefixIcon: const Icon(Icons.search, size: 20),
                        border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(8)),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 12, vertical: 10),
                      ),
                      onChanged: (v) => setStateBS(() => applyFilter(v)),
                    ),
                    const SizedBox(height: 12),
                    Flexible(
                      child: filtered.isEmpty
                          ? const Padding(
                        padding: EdgeInsets.all(24),
                        child: Text('Không tìm thấy kết quả'),
                      )
                          : ListView.separated(
                        shrinkWrap: true,
                        itemCount: filtered.length,
                        separatorBuilder: (_, __) =>
                        const Divider(height: 1),
                        itemBuilder: (_, i) {
                          final e = filtered[i];
                          return ListTile(
                            title: Text(
                              '${e.tenMonHoc} (${e.maMonHoc})',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600),
                            ),
                            subtitle: Text(
                              'Mã LHP: ${e.maLopHocPhan}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () => Navigator.pop(context, e),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedMaLopHocPhan == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Vui lòng chọn Lớp học phần')),
      );
      return;
    }

    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Xác nhận gửi thông báo'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Lớp: $_selectedMaLopHocPhan'),
              const SizedBox(height: 8),
              Text('Tiêu đề: ${_titleCtl.text.trim()}'),
              const SizedBox(height: 8),
              const Text('Nội dung:'),
              const SizedBox(height: 4),
              Text(_contentCtl.text.trim()),
            ],
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Huỷ')),
          ElevatedButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Gửi')),
        ],
      ),
    );
    if (confirm != true) return;

    setState(() => _isSending = true);

    final token = (widget.userData['accessToken'] ?? '').toString();
    final maLop = _selectedMaLopHocPhan!;
    final body = {
      "Title": _titleCtl.text.trim(),
      "Content": _contentCtl.text.trim(),
      "Type": "LopHocPhan", // mặc định, không cho GV chọn
    };

    try {
      final res = await dio.post(
        '${AppConfig.apiBaseUrl}/api/lophocphan/$maLop/guithongbao',
        data: body,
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
        final msg = (res.data is Map && res.data['message'] != null)
            ? res.data['message'].toString()
            : 'Đã gửi thông báo thành công!';
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(msg)));
        }
        _titleCtl.clear();
        _contentCtl.clear();
      } else {
        final err = 'Gửi thất bại (HTTP ${res.statusCode})';
        if (mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(err)));
        }
      }
    } on DioException catch (e) {
      String err;
      if (e.response?.statusCode == 401) {
        err = 'Phiên hết hạn hoặc không có quyền.';
      } else if (e.response?.statusCode == 404) {
        err = 'Không tìm thấy lớp học phần hoặc chưa có sinh viên.';
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        err = 'Timeout! Server không phản hồi (10s)';
      } else if (e.type == DioExceptionType.badResponse) {
        err = 'Server trả lỗi: ${e.response?.statusCode}';
      } else {
        err = 'Mất mạng hoặc lỗi không xác định';
      }
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(err)));
      }
    } finally {
      if (mounted) setState(() => _isSending = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Tạo thông báo',
          style: TextStyle(
              fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<List<GVLopHocPhanVM>>(
          future: _futureLops,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snap.hasError) {
              return Center(
                child: Text('Lỗi: ${snap.error}',
                    style: const TextStyle(color: Colors.red)),
              );
            }
            final lops = snap.data ?? [];
            if (lops.isEmpty) {
              return const Center(child: Text('Không có lớp học phần khả dụng'));
            }

            // nếu có default và chưa set text, prefill text hiển thị (sau khi load)
            if (_selectedMaLopHocPhan != null && _lopCtl.text.isEmpty) {
              final found = lops
                  .where((e) => e.maLopHocPhan == _selectedMaLopHocPhan)
                  .toList();
              if (found.isNotEmpty) {
                _lopCtl.text = _lopDisplay(found.first);
              }
            }

            return Form(
              key: _formKey,
              child: ListView(
                children: [
                  // chọn lớp học phần (readOnly + searchable picker)
                  TextFormField(
                    controller: _lopCtl,
                    readOnly: true,
                    decoration: InputDecoration(
                      labelText: 'Lớp học phần',
                      hintText: 'Chọn lớp học phần',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      suffixIcon: const Icon(Icons.search),
                    ),
                    onTap: () async {
                      final picked = await _openLopPicker();
                      if (picked != null) {
                        setState(() {
                          _selectedMaLopHocPhan = picked.maLopHocPhan;
                          _lopCtl.text = _lopDisplay(picked);
                        });
                      }
                    },
                    validator: (_) => _selectedMaLopHocPhan == null
                        ? 'Vui lòng chọn lớp học phần'
                        : null,
                  ),
                  const SizedBox(height: 12),

                  // tiêu đề
                  TextFormField(
                    controller: _titleCtl,
                    maxLength: 120,
                    decoration: InputDecoration(
                      labelText: 'Tiêu đề',
                      hintText:
                      'VD: Hoãn tiết học ngày ${DateFormat('dd/MM').format(DateTime.now())}',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return 'Vui lòng nhập tiêu đề';
                      if (t.length < 5) return 'Tiêu đề quá ngắn';
                      return null;
                    },
                  ),
                  const SizedBox(height: 8),

                  // nội dung
                  TextFormField(
                    controller: _contentCtl,
                    minLines: 5,
                    maxLines: 10,
                    maxLength: 2000,
                    decoration: InputDecoration(
                      labelText: 'Nội dung',
                      hintText: 'Nhập nội dung thông báo...',
                      border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8)),
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                    ),
                    validator: (v) {
                      final t = (v ?? '').trim();
                      if (t.isEmpty) return 'Vui lòng nhập nội dung';
                      if (t.length < 10) return 'Nội dung quá ngắn';
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),

                  // gửi
                  SizedBox(
                    height: 46,
                    child: ElevatedButton.icon(
                      icon: _isSending
                          ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                          : const Icon(Icons.send),
                      label:
                      Text(_isSending ? 'Đang gửi...' : 'Gửi thông báo'),
                      onPressed: _isSending ? null : _submit,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.black,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8)),
                      ),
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
}
