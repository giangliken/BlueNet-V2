import 'package:flutter/material.dart';

// Nếu bạn đã có màn chat unified:
import '../student/ChatNhom.dart'; // ClassChatPage

// Nếu sau này bạn tách ra file khác (ví dụ class_chat_page.dart), chỉ cần sửa import lại.

class TeacherClassChatPage extends StatelessWidget {
  final String maLopHocPhan;
  final String accessToken;
  final String? tenMonHoc;

  const TeacherClassChatPage({
    super.key,
    required this.maLopHocPhan,
    required this.accessToken,
    this.tenMonHoc,
  });

  @override
  Widget build(BuildContext context) {
    // Wrapper riêng cho GV — sau này cần action / quyền riêng thì thêm ở đây
    return ClassChatPage(
      maLopHocPhan: maLopHocPhan,
      accessToken: accessToken,
      tenMonHoc: tenMonHoc,
    );
  }
}
