import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';

class ClassChatPage extends StatefulWidget {
  final String maLopHocPhan;
  final String accessToken;
  final String? tenMonHoc;

  const ClassChatPage({
    super.key,
    required this.maLopHocPhan,
    required this.accessToken,
    this.tenMonHoc,
  });

  @override
  State<ClassChatPage> createState() => _ClassChatPageState();
}

class _ClassChatPageState extends State<ClassChatPage> {
  late final DatabaseReference _ref;
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scroll = ScrollController();

  bool _atBottom = true;

  late final String _userId;
  late final String _username;
  late final String _fullName;
  late final String _displayName;
  late final String _roleVN;

  @override
  void initState() {
    super.initState();
    _ref = FirebaseDatabase.instance.ref('chats/${widget.maLopHocPhan}/messages');

    // reverse:true => đáy chat ~= offset 0
    _scroll.addListener(() {
      if (!_scroll.hasClients) return;
      _atBottom = _scroll.offset <= 60; // gần đáy thì coi như đang ở đáy
      // gọi setState nhẹ để toggle nút "xuống cuối"
      // tránh spam: chỉ khi thay đổi trạng thái
    });

    final payload = _parseJwt(widget.accessToken);
    _userId   = (payload['userId'] ?? '').toString();
    _username = (payload['username'] ?? '').toString();
    _fullName = (payload['fullName'] ?? payload['fullname'] ?? '').toString();

    final roleRaw = (payload['http://schemas.microsoft.com/ws/2008/06/identity/claims/role'] ?? '').toString();
    final roleMap = {'Student': 'Sinh viên', 'Teacher': 'Giảng viên', 'Admin': 'Quản trị'};
    _roleVN = roleMap[roleRaw] ?? roleRaw;

    _displayName = _fullName.isNotEmpty
        ? (_username.isNotEmpty ? '$_fullName ($_username)' : _fullName)
        : (_username.isNotEmpty ? _username : 'Người dùng');
  }

  @override
  void dispose() {
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  Map<String, dynamic> _parseJwt(String token) {
    try {
      var t = token.trim();
      if (t.startsWith('Bearer ')) t = t.substring(7);
      final parts = t.split('.');
      if (parts.length != 3) return {};
      final normalized = base64Url.normalize(parts[1]);
      final payloadStr = utf8.decode(base64Url.decode(normalized));
      return Map<String, dynamic>.from(json.decode(payloadStr));
    } catch (_) {
      return {};
    }
  }

  Future<void> _send() async {
    final content = _controller.text.trim();
    if (content.isEmpty) return;
    if (_userId.isEmpty) {
      _snack('Token thiếu userId');
      return;
    }
    await _ref.push().set({
      'senderId': _userId,
      'senderName': _displayName,
      'role': _roleVN,
      'content': content,
      'createdAt': ServerValue.timestamp,
    });
    _controller.clear();

    // Nếu đang ở đáy, kéo về đáy (reverse:true => đáy = offset 0)
    if (_atBottom && _scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
      );
    }
  }

  void _jumpToBottom() {
    if (_scroll.hasClients) {
      _scroll.animateTo(
        0,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOut,
      );
    }
  }

  void _snack(String m) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m)));
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.tenMonHoc != null
        ? 'Nhóm chat - ${widget.tenMonHoc}'
        : 'Nhóm chat - ${widget.maLopHocPhan}';

    return Scaffold(
      appBar: AppBar(title: Text(title), backgroundColor: Colors.white,),
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          Column(
            children: [
              Expanded(
                child: StreamBuilder<DatabaseEvent>(
                  stream: _ref.orderByChild('createdAt').limitToLast(200).onValue,
                  builder: (context, snap) {
                    if (snap.connectionState == ConnectionState.waiting) {
                      return const Center(child: CircularProgressIndicator());
                    }
                    final raw = snap.data?.snapshot.value;
                    if (raw == null) return const Center(child: Text('Chưa có tin nhắn'));

                    final map = Map<dynamic, dynamic>.from(raw as Map);
                    final items = map.entries
                        .map((e) {
                      final v = Map<String, dynamic>.from(e.value as Map);
                      v['__key'] = e.key;
                      return v;
                    })
                        .toList()
                      ..sort((a, b) {
                        final ca = (a['createdAt'] ?? 0) as num;
                        final cb = (b['createdAt'] ?? 0) as num;
                        // DESC: mới -> cũ (kết hợp reverse:true để luôn ở đáy mà không animate dài)
                        return cb.compareTo(ca);
                      });

                    return ListView.builder(
                      controller: _scroll,
                      reverse: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: items.length,
                      itemBuilder: (_, i) {
                        final m = items[i];
                        final mine = m['senderId'] == _userId;
                        final ts = (m['createdAt'] ?? 0) as num;
                        final dt = DateTime.fromMillisecondsSinceEpoch(ts.toInt());
                        final hh = dt.hour.toString().padLeft(2, '0');
                        final mm = dt.minute.toString().padLeft(2, '0');

                        // === chỉ đổi màu ===
                        final bubbleColor = mine ? const Color(0xFF2F80FF) : Colors.grey.shade200;
                        final textColor   = mine ? Colors.white : Colors.black87;
                        final metaColor   = mine ? Colors.white.withOpacity(0.85) : Colors.black54;

                        return Align(
                          alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.symmetric(vertical: 4),
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                            constraints: const BoxConstraints(maxWidth: 300),
                            decoration: BoxDecoration(
                              color: bubbleColor, // đổi màu nền bubble
                              borderRadius: BorderRadius.circular(12),
                              boxShadow: const [BoxShadow(blurRadius: 4, color: Colors.black12)],
                            ),
                            child: Column(
                              crossAxisAlignment: mine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
                              children: [
                                if (!mine) ...[
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Text(
                                        (m['senderName'] ?? 'Người dùng').toString(),
                                        style: TextStyle(color: textColor, fontWeight: FontWeight.w700), // đổi màu chữ
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                ],
                                Text(
                                  (m['content'] ?? '').toString(),
                                  style: TextStyle(color: textColor), // đổi màu chữ
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  '$hh:$mm',
                                  style: TextStyle(color: metaColor, fontSize: 12), // đổi màu meta
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
              SafeArea(
                child: Row(
                  children: [
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextField(
                        controller: _controller,
                        textInputAction: TextInputAction.send,
                        minLines: 1,
                        maxLines: 5,
                        autocorrect: false,
                        decoration: const InputDecoration(
                          hintText: 'Nhập tin nhắn...',
                          border: OutlineInputBorder(),
                          isDense: true,
                        ),
                        onSubmitted: (_) => _send(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(icon: const Icon(Icons.send), onPressed: _send),
                    const SizedBox(width: 8),
                  ],
                ),
              ),
            ],
          ),

          // Nút “xuống cuối” khi người dùng đang xem tin cũ
          Positioned(
            right: 12,
            bottom: 72,
            child: AnimatedBuilder(
              animation: _scroll, // ScrollController là Listenable -> dùng AnimatedBuilder
              builder: (_, __) {
                final show = _scroll.hasClients ? _scroll.offset > 60 : false;
                if (!show) return const SizedBox.shrink();
                return FloatingActionButton.small(
                  onPressed: _jumpToBottom,
                  child: const Icon(Icons.arrow_downward),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
