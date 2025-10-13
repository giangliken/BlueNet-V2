import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';

import '../../config.dart';
import 'AttendanceSuccessScreen.dart'; // màn điểm danh thành công

class CustomQRScannerScreen extends StatefulWidget {
  final Map<String, dynamic> userData;
  final String mssv;
  final String accessToken;
  final String deviceId;
  const CustomQRScannerScreen({
    super.key,
    required this.mssv,
    required this.accessToken,
    required this.deviceId,
    required this.userData
  });

  @override
  State<CustomQRScannerScreen> createState() => _CustomQRScannerScreenState();
}

class _CustomQRScannerScreenState extends State<CustomQRScannerScreen> {
  final MobileScannerController controller = MobileScannerController(
    torchEnabled: false,
    formats: [BarcodeFormat.qrCode],
    facing: CameraFacing.back,
  );

  double zoomLevel = 1.0;
  bool _isTorchOn = false;
  bool _isProcessing = false;

  void _onDetect(BarcodeCapture capture) async {
    final code = capture.barcodes.first.rawValue;
    if (code != null && !_isProcessing) {
      setState(() => _isProcessing = true);
      await _submitCheckIn(code);
      setState(() => _isProcessing = false);
    }
  }

  Future<void> _submitCheckIn(String code) async {
    final position = await _getCurrentPosition();
    if (position == null) {
      _showMessage("Không thể lấy vị trí, hãy bật GPS và cấp quyền!");
      // Không cần resumeCamera, chỉ cần set _isProcessing = false là scan tiếp được
      return;
    }

    final body = {
      "code": code,
      "latitude": position.latitude,
      "longitude": position.longitude,
      "deviceId": widget.deviceId,
    };

    try {
      final dio = Dio();
      final res = await dio.post(
        '${AppConfig.apiBaseUrl}/api/diemdanh/thuchien',
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer ${widget.accessToken}',
            'Content-Type': 'application/json',
          },
          sendTimeout: const Duration(seconds: 10),
          receiveTimeout: const Duration(seconds: 10),
        ),
      );
      if (res.statusCode == 200) {
        final data = res.data;
        if (data['result'] == true) {
          if (mounted) {
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => AttendanceSuccessScreen(
                  message: data['message'] ?? 'Điểm danh thành công!',
                  userData: widget.userData,
                ),
              ),
            );
          }
        } else {
          _showDialogError(data['message'] ?? 'Điểm danh thất bại!');
          // Chỉ cần set _isProcessing = false, camera tự scan lại
        }
      } else {
        _showDialogError("API trả về lỗi: ${res.statusCode}");
      }
    } on DioException catch (e) {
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
      _showDialogError(msg);
    } catch (e) {
      _showDialogError('Đã xảy ra lỗi: $e');
    }
    // Lưu ý: _isProcessing đã được set false ở _onDetect rồi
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

  void _showDialogError(String message) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text("Lỗi"),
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
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Camera Preview
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),
          // Top Bar: Close + Flash
          Positioned(
            top: MediaQuery.of(context).padding.top + 16,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                InkWell(
                  borderRadius: BorderRadius.circular(32),
                  onTap: () => Navigator.pop(context),
                  child: CircleAvatar(
                    backgroundColor: Colors.white.withOpacity(0.8),
                    child: Icon(Icons.close, color: Colors.black, size: 28),
                  ),
                ),
                Icon(Icons.circle, color: Colors.green, size: 14),
                IconButton(
                  icon: Icon(
                    _isTorchOn ? Icons.flash_on : Icons.flash_off,
                    color: Colors.white, size: 28,
                  ),
                  onPressed: () async {
                    await controller.toggleTorch();
                    setState(() {
                      _isTorchOn = !_isTorchOn;
                    });
                  },
                ),
              ],
            ),
          ),
          Center(
            child: Container(
              width: 230,
              height: 230,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(32),
                border: Border.all(color: Colors.white70, width: 4),
                color: Colors.white.withOpacity(0.07),
              ),
            ),
          ),
          Positioned(
            bottom: 90,
            left: 32,
            right: 32,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: () {
                    zoomLevel = (zoomLevel - 0.2).clamp(1.0, 3.0);
                    controller.setZoomScale(zoomLevel);
                    setState(() {});
                  },
                  icon: Icon(Icons.zoom_out, color: Colors.white, size: 28),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${zoomLevel.toStringAsFixed(1)}x',
                    style: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    zoomLevel = (zoomLevel + 0.2).clamp(1.0, 3.0);
                    controller.setZoomScale(zoomLevel);
                    setState(() {});
                  },
                  icon: Icon(Icons.zoom_in, color: Colors.white, size: 28),
                ),
              ],
            ),
          ),
          Positioned(
            bottom: 24,
            left: 0,
            right: 0,
            child: Center(
              child: RichText(
                text: TextSpan(
                  text: "Tài khoản: ",
                  style: TextStyle(color: Colors.white, fontSize: 18),
                  children: [
                    TextSpan(
                      text: widget.mssv,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                        fontSize: 20,
                        letterSpacing: 0.5,
                      ),
                    )
                  ],
                ),
              ),
            ),
          ),
          if (_isProcessing)
            Container(
              color: Colors.black45,
              child: Center(child: CircularProgressIndicator(color: Colors.white)),
            ),
        ],
      ),
    );
  }
}
