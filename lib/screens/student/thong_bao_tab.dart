import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThongBaoScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const ThongBaoScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<ThongBaoScreen> createState() => _ThongBaoScreenState();
}

class _ThongBaoScreenState extends State<ThongBaoScreen> {
  late DatabaseReference _notiRef;
  StreamSubscription<DatabaseEvent>? _subAdded;

  String? userId;
  final Set<String> _seenKeys = {};
  List<Map<String, dynamic>> thongBaoList = [];
  bool isLoading = true;

  // ====== Luật phân loại quan trọng / ít quan trọng ======
  static const Set<String> _IMPORTANT_TYPES = {
    'giangvien', 'nhacnho', 'canhbao','lophocphan'
  };

  @override
  void initState() {
    super.initState();
    _initUserIdAndListen();
  }

  @override
  void dispose() {
    _subAdded?.cancel();
    super.dispose();
  }

  String _normType(dynamic val) {
    final t = (val ?? 'khac').toString().toLowerCase().trim();
    if (t == 'LopHocPhan') return 'lophocphan';
    if (t == 'giảng viên') return 'giangvien';
    if (t == 'nhắc nhở') return 'nhacnho';
    if (t == 'cảnh báo') return 'canhbao';
    return t;
  }

  bool _isImportant(dynamic type) => _IMPORTANT_TYPES.contains(_normType(type));

  IconData _iconFor(dynamic type) {
    switch (_normType(type)) {
      case 'giangvien':
      case 'lophocphan':
        return Icons.school;
      case 'nhacnho':
        return Icons.alarm;
      case 'canhbao':
        return Icons.warning;
      default:
        return Icons.notifications;
    }
  }

  Color _iconColorFor(dynamic type) {
    switch (_normType(type)) {
      case 'giangvien':
      case 'lophocphan':
        return Colors.blue;
      case 'nhacnho':
        return Colors.orange;
      case 'canhbao':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  Map<String, dynamic>? _asStringKeyMap(Object? raw) {
    if (raw is Map) {
      return raw.map((k, v) => MapEntry(k?.toString() ?? '', v));
    }
    return null;
  }

  Future<void> _initUserIdAndListen() async {
    try {
      userId = widget.userData['userId']?.toString();

      if (userId == null || userId!.isEmpty) {
        final accessToken = widget.userData['accessToken'];
        if (accessToken != null) {
          userId = extractUserIdFromAccessToken(accessToken);
        }
      }

      if (userId == null || userId!.isEmpty) {
        if (!mounted) return;
        setState(() => isLoading = false);
        return;
      }

      // 1) đọc cache trước để hiện ngay
      await _loadCache();

      _notiRef = FirebaseDatabase.instance.ref('notifications/$userId');

      // 2) load hiện có 1 lần (an toàn kiểu)
      await _reloadFromServer();

      // 3) nghe item mới, chống trùng bằng _seenKeys
      _subAdded = _notiRef.onChildAdded.listen((event) {
        try {
          final key = event.snapshot.key;
          if (key == null || _seenKeys.contains(key)) return;

          final data = _asStringKeyMap(event.snapshot.value);
          if (data == null) return;

          _seenKeys.add(key);
          if (!mounted) return;
          setState(() {
            thongBaoList.insert(0, {
              'title': (data['title'] ?? '').toString(),
              'content': (data['content'] ?? '').toString(),
              'time': data['time'],
              'type': (data['type'] ?? 'khac').toString(),
              'senderUserId': (data['senderUserId'] ?? '').toString(),
              'senderName': (data['senderName'] ?? '').toString(),
              'tenMonHoc': (data['tenMonHoc'] ?? '').toString(),
              'maLopHocPhan': (data['maLopHocPhan'] ?? '').toString(),
              '_key': key,
            });
          });
          _saveCache();
        } catch (_) {/* nuốt lỗi để không văng app */}
      }, onError: (e, st) {
        // tránh văng app nếu stream throw
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => isLoading = false);
    }
  }

  Future<void> _reloadFromServer() async {
    final snapshot = await _notiRef.get();
    final loaded = <Map<String, dynamic>>[];
    final newSeen = <String>{};

    for (final child in snapshot.children) {
      final key = child.key;
      if (key == null) continue;
      final data = _asStringKeyMap(child.value);
      if (data == null) continue;

      newSeen.add(key);
      loaded.add({
        'title': (data['title'] ?? '').toString(),
        'content': (data['content'] ?? '').toString(),
        'time': data['time'],
        'type': (data['type'] ?? 'khac').toString(),
        'senderUserId': (data['senderUserId'] ?? '').toString(),
        'senderName': (data['senderName'] ?? '').toString(),
        'tenMonHoc': (data['tenMonHoc'] ?? '').toString(),
        'maLopHocPhan': (data['maLopHocPhan'] ?? '').toString(),
        '_key': key,
      });
    }

    if (!mounted) return;
    setState(() {
      thongBaoList = loaded.reversed.toList();
      _seenKeys
        ..clear()
        ..addAll(newSeen);
      isLoading = false;
    });
    _saveCache();
  }

  Future<void> _refresh() async {
    try {
      await _reloadFromServer();
    } catch (_) {}
  }

  Future<void> _loadCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final s = prefs.getString('noti_cache_${userId ?? ""}');
      if (s != null && s.isNotEmpty) {
        final decoded = jsonDecode(s);
        if (decoded is List) {
          final list = decoded
              .map<Map<String, dynamic>>((e) => Map<String, dynamic>.from(e as Map))
              .toList();
          if (!mounted) return;
          setState(() {
            thongBaoList = list;
            // vẫn để isLoading=true cho tới khi xong get() server
          });
          // seed _seenKeys để khỏi add trùng khi onChildAdded bắn lại
          _seenKeys.clear();
          for (final m in list) {
            final k = m['_key']?.toString();
            if (k != null && k.isNotEmpty) _seenKeys.add(k);
          }
        }
      }
    } catch (_) {/* im lặng nếu cache hỏng */}
  }

  Future<void> _saveCache() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('noti_cache_${userId ?? ""}', jsonEncode(thongBaoList));
    } catch (_) {}
  }

  String? extractUserIdFromAccessToken(String accessToken) {
    try {
      final parts = accessToken.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final payloadMap = json.decode(utf8.decode(base64Url.decode(normalized)));
      return payloadMap['userId']?.toString();
    } catch (_) {
      return null;
    }
  }

  // ====== Time format: relative <= 3 ngày, else full ======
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

  String _formatTime(dynamic time) {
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

  Widget _buildList(List<Map<String, dynamic>> items) {
    if (isLoading && thongBaoList.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (items.isEmpty) {
      return RefreshIndicator(
        onRefresh: _refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          children: const [
            SizedBox(height: 160),
            Center(child: Text('Không có thông báo nào!')),
            SizedBox(height: 300),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _refresh,
      child: ListView.builder(
        physics: const AlwaysScrollableScrollPhysics(),
        itemCount: items.length,
        itemBuilder: (context, index) {
          final tb = items[index];
          final icon = _iconFor(tb['type']);
          final iconColor = _iconColorFor(tb['type']);

          return Card(
            color: Colors.white,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 12),
            child: InkWell(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (context) => AlertDialog(
                    title: Text(tb['title'] ?? 'Chi tiết thông báo'),
                    content: Text(tb['content'] ?? 'Không có nội dung'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(context),
                        child: const Text('Đóng'),
                      )
                    ],
                  ),
                );
              },
              child: ListTile(
                //contentPadding: const EdgeInsets.all(16),
                leading: CircleAvatar(
                  radius: 20,
                  backgroundColor: Colors.indigo.withOpacity(0.08),
                  child: const Icon(Icons.notifications_rounded, color: Colors.indigo, size: 18),
                ),

                title: Text(
                  tb['title'] ?? '',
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
                      'Từ: ${tb['senderName'] ?? 'Hệ thống'}   ${_formatTime(tb['time'])}',
                      style: const TextStyle(fontSize: 12, color: Colors.black54),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final important = thongBaoList.where((e) => _isImportant(e['type'])).toList();
    final less = thongBaoList.where((e) => !_isImportant(e['type'])).toList();

    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: Colors.white,
        appBar: AppBar(
          backgroundColor: Colors.white,
          title: const Text('Thông báo', style: TextStyle(color: Colors.black)),
          iconTheme: const IconThemeData(color: Colors.black),
          elevation: 1,
          bottom: TabBar(
            labelColor: Colors.black,
            indicatorColor: Colors.black,
            tabs: [
              Tab(text: 'Quan trọng (${important.length})'),
              Tab(text: 'Khác (${less.length})'),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            _buildList(important),
            _buildList(less),
          ],
        ),
      ),
    );
  }
}
