import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class ThongBaoScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  const ThongBaoScreen({Key? key, required this.userData}) : super(key: key);

  @override
  State<ThongBaoScreen> createState() => _ThongBaoScreenState();
}

class _ThongBaoScreenState extends State<ThongBaoScreen> {
  late DatabaseReference _notiRef;
  String? userId;
  List<Map<String, dynamic>> thongBaoList = [];

  @override
  void initState() {
    super.initState();
    _initUserIdAndListen();
  }

  Future<void> _initUserIdAndListen() async {
    userId = widget.userData['userId']?.toString();

    if (userId == null || userId!.isEmpty) {
      final accessToken = widget.userData['accessToken'];
      if (accessToken != null) {
        userId = extractUserIdFromAccessToken(accessToken);
      }
    }

    if (userId == null || userId!.isEmpty) return;

    _notiRef = FirebaseDatabase.instance.ref().child('notifications').child(userId!);

    _notiRef.onChildAdded.listen((event) {
      final data = event.snapshot.value as Map<dynamic, dynamic>;
      setState(() {
        thongBaoList.insert(0, {
          'title': data['title'] ?? '',
          'content': data['content'] ?? '',
          'time': data['time'] ?? '',
          'type': data['type'] ?? 'khac',
          'senderUserId': data['senderUserId'] ?? '',
          'senderName': data['senderName'] ?? '',
          'tenMonHoc': data['tenMonHoc'] ?? '',
          'maLopHocPhan': data['maLopHocPhan'] ?? '',
        });
      });
    });

    final snapshot = await _notiRef.get();
    final loaded = <Map<String, dynamic>>[];
    for (var child in snapshot.children) {
      final data = child.value as Map<dynamic, dynamic>;
      loaded.add({
        'title': data['title'] ?? '',
        'content': data['content'] ?? '',
        'time': data['time'] ?? '',
        'type': data['type'] ?? 'khac',
        'senderUserId': data['senderUserId'] ?? '',
        'senderName': data['senderName'] ?? '',
        'tenMonHoc': data['tenMonHoc'] ?? '',
        'maLopHocPhan': data['maLopHocPhan'] ?? '',
      });
    }
    setState(() {
      thongBaoList = loaded.reversed.toList();
    });
  }

  String? extractUserIdFromAccessToken(String accessToken) {
    try {
      final parts = accessToken.split('.');
      if (parts.length != 3) return null;
      final payload = parts[1];
      final normalized = base64Url.normalize(payload);
      final payloadMap = json.decode(utf8.decode(base64Url.decode(normalized)));
      return payloadMap['userId']?.toString();
    } catch (e) {
      return null;
    }
  }

  String _formatTime(dynamic time) {
    if (time == null) return '';
    try {
      final dt = DateTime.parse(time);
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')} ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}/${dt.year}';
    } catch (_) {
      return time.toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text('Thông báo', style: TextStyle(color: Colors.black)),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      body: Container(
        color: Colors.white,
        child: thongBaoList.isEmpty
            ? const Center(child: Text('Không có thông báo nào!'))
            : ListView.builder(
          itemCount: thongBaoList.length,
          itemBuilder: (context, index) {
            final tb = thongBaoList[index];
            IconData icon;
            Color iconColor;
            switch (tb['type']) {
              case 'giangvien':
              case 'LopHocPhan':
                icon = Icons.school;
                iconColor = Colors.blue;
                break;
              case 'nhacnho':
                icon = Icons.alarm;
                iconColor = Colors.orange;
                break;
              case 'canhbao':
                icon = Icons.warning;
                iconColor = Colors.red;
                break;
              default:
                icon = Icons.notifications;
                iconColor = Colors.grey;
            }

            return Card(
              color: Colors.white,
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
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
                  contentPadding: const EdgeInsets.all(16),
                  leading: Icon(icon, color: iconColor),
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
      ),
    );
  }
}
