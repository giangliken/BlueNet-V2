import 'package:flutter/material.dart';

class ThongBaoScreen extends StatefulWidget {
  @override
  State<ThongBaoScreen> createState() => _ThongBaoScreenState();
}

class _ThongBaoScreenState extends State<ThongBaoScreen> {
  // Danh sách thông báo tĩnh
  List<Map<String, dynamic>> thongBaoList = [
    {
      'title': 'Thông báo từ giảng viên',
      'content': 'Hôm nay lớp học sẽ bắt đầu lúc 13:30.',
      'time': '10:00 AM',
      'sender_id': 'GV001',
      'type': 'giangvien',
    },
    {
      'title': 'Nhắc nhở buổi học',
      'content': 'Bạn có buổi học môn Flutter vào lúc 14:00 hôm nay.',
      'time': '11:00 AM',
      'sender_id': 'SYSTEM',
      'type': 'nhacnho',
    },
    {
      'title': 'Cảnh báo điểm danh',
      'content': 'Bạn đã vắng mặt 2 buổi không phép. Vui lòng chú ý!',
      'time': '12:00 PM',
      'sender_id': 'SYSTEM',
      'type': 'canhbao',
    },
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white, // ✅ Màu nền trắng toàn màn hình
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Thông báo',
          style: TextStyle(color: Colors.black),
        ),
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 1,
      ),
      body: Container(
        color: Colors.white, // Màu nền trắng cho phần thân
        child: thongBaoList.isEmpty
            ? const Center(child: CircularProgressIndicator())
            : ListView.builder(
          itemCount: thongBaoList.length,
          itemBuilder: (context, index) {
            final tb = thongBaoList[index];
            IconData icon;
            Color iconColor;

            switch (tb['type']) {
              case 'giangvien':
                icon = Icons.person;
                iconColor = Colors.blue;
                break;
              case 'nhacnho':
                icon = Icons.access_time;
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
              color: Colors.white, // Nền trắng cho từng thông báo
              elevation: 1,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(16),
                leading: Icon(icon, color: iconColor),
                title: Text(
                  tb['title'],
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: Text(tb['content']),
                ),
                trailing: Text(
                  tb['time'],
                  style: const TextStyle(fontSize: 12, color: Colors.grey),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
