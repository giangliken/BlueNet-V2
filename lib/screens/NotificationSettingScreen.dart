import 'package:flutter/material.dart';

class NotificationSettingScreen extends StatefulWidget {
  @override
  _NotificationSettingScreenState createState() => _NotificationSettingScreenState();
}

class _NotificationSettingScreenState extends State<NotificationSettingScreen> {
  bool isNotificationEnabled = true;
  bool receiveNews = true;
  bool receiveDocuments = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cài đặt thông báo'),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 0,
      ),
      body: Container(
        color: Colors.white,
        child: ListView(

          padding: const EdgeInsets.all(16),
          children: [
            // Dòng 1: Cho phép nhận thông báo
            SwitchListTile(
              title: Text('Cho phép nhận thông báo'),
              value: isNotificationEnabled,
              onChanged: (value) {
                setState(() {
                  isNotificationEnabled = value;
                });
              },
            ),

            const SizedBox(height: 16),

            // Dòng 2: Loại thông báo muốn nhận
            Text(
              'Loại thông báo muốn nhận:',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 8),

            // Dòng 3: Tin tức
            CheckboxListTile(
              title: Text('Tin tức'),
              value: receiveNews,
              onChanged: isNotificationEnabled
                  ? (value) {
                setState(() {
                  receiveNews = value ?? false;
                });
              }
                  : null,
            ),

            // Dòng 4: Văn bản
            CheckboxListTile(
              title: Text('Văn bản'),
              value: receiveDocuments,
              onChanged: isNotificationEnabled
                  ? (value) {
                setState(() {
                  receiveDocuments = value ?? false;
                });
              }
                  : null,
            ),
          ],
        ),
      ),
    );
  }
}
