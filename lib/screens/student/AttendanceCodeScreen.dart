import 'package:flutter/material.dart';
import 'package:pin_code_fields/pin_code_fields.dart';
import 'package:geolocator/geolocator.dart';
import 'package:dio/dio.dart';

import 'AttendanceSuccessScreen.dart';
import 'CustomQRScannerScreen.dart';
import '../../config.dart';

class AttendanceCodeScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String? faceTicketId;
  const AttendanceCodeScreen({super.key, required this.userData,this.faceTicketId});

  @override
  State<AttendanceCodeScreen> createState() => _AttendanceCodeScreenState();
}

class _AttendanceCodeScreenState extends State<AttendanceCodeScreen> {
  String code = '';
  bool _isProcessing = false;
  String? _resultMessage;

  String get deviceId => widget.userData['deviceId'] ?? 'unknown-device';
  String get accessToken => widget.userData['accessToken'] ?? '';
  Dio dio = Dio();

  Future<void> _submitCheckIn() async {
    FocusScope.of(context).unfocus();
    setState(() {
      _isProcessing = true;
      _resultMessage = null;
    });

    final position = await _getCurrentPosition();
    if (position == null) {
      _showMessage("Không thể lấy vị trí, hãy bật GPS và cấp quyền!");
      setState(() => _isProcessing = false);
      return;
    }

    final body = {
      "code": code,
      "latitude": position.latitude,
      "longitude": position.longitude,
      "deviceId": deviceId,
    };

    try {
      final res = await dio.post(
        '${AppConfig.apiBaseUrl}/api/diemdanh/thuchien',
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer $accessToken',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      print('Status code: ${res.statusCode}');
      print('Body: ${res.data}');
      if (res.statusCode == 200) {
        final data = res.data;
        setState(() {
          _resultMessage = data['message'] ?? 'Lỗi không xác định';
          _isProcessing = false;
        });
        if (data['result'] == true) {
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => AttendanceSuccessScreen(message: _resultMessage ?? '',userData: widget.userData,),
            ),
          );
        } else {
          _showResultDialog(false, _resultMessage ?? '');
        }
      } else {
        setState(() => _isProcessing = false);
        _showResultDialog(false, "API trả về lỗi: ${res.statusCode}\n${res.data}");
      }
    } on DioException catch (e) {
      setState(() => _isProcessing = false);
      String msg;
      if (e.response?.statusCode == 404) {
        msg = 'Không tìm thấy buổi điểm danh!';
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        msg = 'Timeout! Server không phản hồi (timeout 10s)';
      } else if (e.type == DioExceptionType.badResponse) {
        msg = 'Server trả về lỗi: ${e.response?.statusCode}\n${e.response?.data}';
      } else if (e.type == DioExceptionType.unknown) {
        msg = 'Lỗi mạng hoặc không xác định (network error)';
      } else {
        msg = 'Lỗi không xác định: ${e.message}';
      }
      _showResultDialog(false, msg);
    } catch (e) {
      setState(() => _isProcessing = false);
      _showResultDialog(false, 'Đã xảy ra lỗi: $e');
    }
  }

  Future<Position?> _getCurrentPosition() async {
    bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      _showMessage('Hãy bật GPS để sử dụng chức năng này!');
      return null;
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied) {
        _showMessage('Bạn cần cấp quyền truy cập vị trí!');
        return null;
      }
    }

    if (permission == LocationPermission.deniedForever) {
      _showMessage('Bạn đã từ chối quyền vị trí vĩnh viễn!');
      return null;
    }

    return await Geolocator.getCurrentPosition(desiredAccuracy: LocationAccuracy.high);
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _showResultDialog(bool isSuccess, String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(isSuccess ? "Thành công" : "Thất bại"),
        content: Text(message),
        actions: [
          TextButton(
            child: Text("OK"),
            onPressed: () => Navigator.pop(ctx),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bgColor = Color(0xFFF3F6F9);
    final mssv = widget.userData['mssv'] ?? '';
    return Scaffold(
      backgroundColor: bgColor,
      appBar: AppBar(
        title: Text("Điểm danh"),
        centerTitle: true,
        leading: BackButton(),
        actions: [
          IconButton(
            icon: Icon(Icons.qr_code_scanner, color: Colors.black, size: 28),
            tooltip: "Quét mã QR",
            onPressed: () async {
              final result = await Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (context) => CustomQRScannerScreen(
                    mssv: mssv,
                    accessToken: accessToken,
                    deviceId: deviceId,
                    userData: widget.userData,
                  ),
                ),
              );
              if (result != null && result is String) {
                setState(() {
                  code = result;
                });
                if (result.length == 4) _submitCheckIn();
              }
            },
          ),
          SizedBox(width: 12),
        ],
        elevation: 0,
        backgroundColor: bgColor,
        foregroundColor: Colors.black,
      ),
      body: Center(
        child: SingleChildScrollView(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18.0),
            child: Container(
              padding: EdgeInsets.symmetric(horizontal: 18, vertical: 28),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(18),
                boxShadow: [BoxShadow(color: Colors.black12, blurRadius: 4)],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Điểm danh',
                    style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Mã điểm danh do giảng viên cung cấp',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, color: Colors.black54),
                  ),
                  SizedBox(height: 20),
                  PinCodeTextField(
                    appContext: context,
                    length: 4,
                    autoFocus: true,
                    controller: TextEditingController(text: code),
                    keyboardType: TextInputType.number,
                    animationType: AnimationType.fade,
                    pinTheme: PinTheme(
                      shape: PinCodeFieldShape.box,
                      borderRadius: BorderRadius.circular(10),
                      fieldHeight: 50,
                      fieldWidth: 50,
                      activeFillColor: Colors.white,
                      inactiveFillColor: Colors.white,
                      selectedFillColor: Colors.white,
                      activeColor: Colors.black26,
                      selectedColor: Colors.blueAccent,
                      inactiveColor: Colors.black12,
                    ),
                    backgroundColor: Colors.white,
                    enableActiveFill: true,
                    onChanged: (value) {
                      setState(() {
                        code = value;
                        _resultMessage = null;
                      });
                    },
                  ),
                  SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: code.length == 4 ? Colors.blue : Colors.grey[300],
                        foregroundColor: code.length == 4 ? Colors.white : Colors.black54,
                        padding: EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        elevation: 0,
                      ),
                      onPressed: (code.length == 4 && !_isProcessing)
                          ? _submitCheckIn
                          : null,
                      child: _isProcessing
                          ? SizedBox(
                          width: 20, height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                          : Text('Xác nhận', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text('Thoát', style: TextStyle(color: Colors.black54)),
                  ),
                  if (_resultMessage != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        _resultMessage!,
                        style: TextStyle(color: Colors.red),
                        textAlign: TextAlign.center,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
