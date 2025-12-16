import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:dio/dio.dart';
import 'package:geolocator/geolocator.dart';
import '../../config.dart';
import 'AttendanceSuccessScreen.dart';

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
    required this.userData,
  });

  @override
  State<CustomQRScannerScreen> createState() => _CustomQRScannerScreenState();
}

class _CustomQRScannerScreenState extends State<CustomQRScannerScreen> {
  final MobileScannerController controller = MobileScannerController(
    torchEnabled: false,
    formats: [BarcodeFormat.qrCode],
    facing: CameraFacing.back,
    // 1. Giảm tốc độ quét để camera có thời gian lấy nét và xử lý hình ảnh tốt hơn
    detectionSpeed: DetectionSpeed.noDuplicates,
    // 2. Tắt trả về ảnh nếu không dùng để giảm tải bộ nhớ
    returnImage: false,
    // 3. QUAN TRỌNG NHẤT: Thiết lập độ phân giải cao (HD hoặc Full HD)
    // Size(1280, 720) là chuẩn HD, nét và mượt trên đa số điện thoại.
    // Nếu muốn nét căng đét có thể thử Size(1920, 1080) nhưng máy yếu có thể lag.
    cameraResolution: const Size(1280, 720),
  );

  double zoomLevel = 1.0;
  bool _isTorchOn = false;
  bool _isProcessing = false;

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  void _onDetect(BarcodeCapture capture) async {
    final code = capture.barcodes.first.rawValue;

    if (code != null && !_isProcessing) {
      _isProcessing = true;

      /// NGĂN SCAN LIÊN TỤC — DỪNG CAMERA NGAY
      await controller.stop();

      await _submitCheckIn(code);

      /// Nếu vẫn đang ở màn scan + API báo lỗi → bật scan lại
      if (mounted && !_navigatedSuccess) {
        _isProcessing = false;
        await controller.start();
        setState(() {});
      }
    }
  }

  bool _navigatedSuccess = false;

  Future<void> _submitCheckIn(String code) async {
    final position = await _getCurrentPosition();
    if (position == null) {
      _showMessage("Không thể lấy vị trí, hãy bật GPS và cấp quyền!");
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

      if (!mounted) return;

      if (res.statusCode == 200) {
        final data = res.data;

        if (data['result'] == true) {
          _navigatedSuccess = true; // KHÔNG SCAN LẠI

          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (context) => AttendanceSuccessScreen(
                message: data['message'] ?? 'Điểm danh thành công!',
                userData: widget.userData,
              ),
            ),
          );

        } else {
          _showResultDialog(false, data['message'] ?? 'Điểm danh thất bại!');
        }

      } else {
        String msg = "";
        if (res.data is Map && res.data.containsKey('message')) {
          msg = res.data['message'] ?? "";
        } else if (res.data is String) {
          msg = res.data;
        } else {
          msg = "Đã xảy ra lỗi không xác định!";
        }
        _showResultDialog(false, msg);
      }
    } on DioException catch (e) {
      String msg;

      if (e.response?.statusCode == 404) {
        msg = 'Không tìm thấy buổi điểm danh!';
      } else if (e.type == DioExceptionType.connectionTimeout ||
          e.type == DioExceptionType.sendTimeout ||
          e.type == DioExceptionType.receiveTimeout) {
        msg = 'Timeout! Server không phản hồi (timeout 10s)';
      } else if (e.type == DioExceptionType.badResponse &&
          e.response?.data != null) {
        var err = e.response!.data;
        if (err is Map && err['message'] != null) {
          msg = err['message'];
        } else {
          msg = err.toString();
        }
      } else if (e.type == DioExceptionType.unknown) {
        msg = 'Lỗi mạng hoặc không xác định (network error)';
      } else {
        msg = 'Lỗi không xác định: ${e.message}';
      }

      _showResultDialog(false, msg);

    } catch (e) {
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

    return await Geolocator.getCurrentPosition(
      desiredAccuracy: LocationAccuracy.high,
    );
  }

  void _showMessage(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating),
    );
  }

  void _showResultDialog(bool isSuccess, String message) {
    showDialog(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.error_outline, color: Colors.red, size: 48),
              const SizedBox(height: 18),
              Text(
                message,
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.red[800],
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.close),
                  label: const Text("Đóng"),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red[400],
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);

                    /// LỖI → đóng dialog → bật scan lại
                    if (mounted && !_navigatedSuccess) {
                      _isProcessing = false;
                      controller.start();
                      setState(() {});
                    }
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          MobileScanner(
            controller: controller,
            onDetect: _onDetect,
          ),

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
                    child: const Icon(Icons.close, color: Colors.black, size: 28),
                  ),
                ),
                const Icon(Icons.circle, color: Colors.green, size: 14),
                IconButton(
                  icon: Icon(
                    _isTorchOn ? Icons.flash_on : Icons.flash_off,
                    color: Colors.white, size: 28,
                  ),
                  onPressed: () async {
                    await controller.toggleTorch();
                    setState(() => _isTorchOn = !_isTorchOn);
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
                  icon: const Icon(Icons.zoom_out, color: Colors.white, size: 28),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(
                    '${zoomLevel.toStringAsFixed(1)}x',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  onPressed: () {
                    zoomLevel = (zoomLevel + 0.2).clamp(1.0, 3.0);
                    controller.setZoomScale(zoomLevel);
                    setState(() {});
                  },
                  icon: const Icon(Icons.zoom_in, color: Colors.white, size: 28),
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
                  style: const TextStyle(color: Colors.white, fontSize: 18),
                  children: [
                    TextSpan(
                      text: widget.mssv,
                      style: const TextStyle(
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

          if (_isProcessing || _navigatedSuccess)
            Container(
              color: Colors.black45,
              child: const Center(
                child: CircularProgressIndicator(color: Colors.white),
              ),
            ),
        ],
      ),
    );
  }
}
