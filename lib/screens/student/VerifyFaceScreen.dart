import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

// ==========================================
// 1. CẤU HÌNH & MODEL DATA
// ==========================================

const String kModelAsset = 'assets/models/facenet_512.tflite';

// ==========================================
// 2. MÀN HÌNH VERIFY (XÁC THỰC)
// ==========================================

class VerifyFaceScreen extends StatefulWidget {
  final String apiBaseUrl;
  final String accessToken;

  const VerifyFaceScreen({
    super.key,
    required this.apiBaseUrl,
    required this.accessToken,
  });

  @override
  State<VerifyFaceScreen> createState() => _VerifyFaceScreenState();
}

class _VerifyFaceScreenState extends State<VerifyFaceScreen> with WidgetsBindingObserver {
  // Camera & ML Vars
  CameraController? _camera;
  CameraDescription? _frontCamera;
  tfl.Interpreter? _interpreter;
  FaceDetector? _detector;

  // State Vars
  bool _isBusy = false;       // Đang xử lý API
  bool _isDetecting = false;  // Đang xử lý frame stream
  bool _faceValid = false;    // Trạng thái mặt hợp lệ (UI Xanh/Đỏ)
  String _guideText = "Đang khởi tạo...";

  // -- Biến đếm ngược --
  Timer? _countdownTimer;
  int _countdownValue = 0;

  // Model Params
  late int _inW, _inH, _embedLen;
  late String _modelTag;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAll();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _resetTimer();
    _stopStream();
    _detector?.close();
    _interpreter?.close();
    _camera?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_camera == null || !_camera!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _resetTimer();
      _stopStream();
      _camera?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _initCamera();
    }
  }

  Future<void> _initAll() async {
    try {
      final cams = await availableCameras();
      _frontCamera = cams.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );

      // Dùng Fast mode cho stream mượt mà
      _detector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.fast,
          enableLandmarks: true,
          enableContours: false,
          minFaceSize: 0.15,
        ),
      );

      _interpreter = await tfl.Interpreter.fromAsset(
        kModelAsset,
        options: tfl.InterpreterOptions()..threads = 2,
      );

      final inShape = _interpreter!.getInputTensor(0).shape;
      final outShape = _interpreter!.getOutputTensor(0).shape;
      if (inShape.length != 4 || inShape.last != 3) {
        throw 'Model input error.';
      }
      _inH = inShape[1];
      _inW = inShape[2];
      _embedLen = outShape.last;
      _modelTag = 'FaceNet-${_inW}x${_inH}-${_embedLen}d';

      await _initCamera();

    } catch (e) {
      if (!mounted) return;
      _toast('Lỗi khởi tạo: $e');
      Navigator.pop(context, null);
    }
  }

  Future<void> _initCamera() async {
    if (_frontCamera == null) return;
    _camera = CameraController(
      _frontCamera!,
      ResolutionPreset.veryHigh,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    try {
      await _camera!.initialize();
      if (!mounted) return;
      setState(() {});
      _startStream();
    } catch (e) {
      debugPrint("Camera init error: $e");
    }
  }

  void _startStream() {
    if (_camera == null || !_camera!.value.isInitialized) return;
    try {
      _camera!.startImageStream(_processCameraImage);
    } catch (e) {
      debugPrint("Start stream error: $e");
    }
  }

  Future<void> _stopStream() async {
    if (_camera != null && _camera!.value.isStreamingImages) {
      await _camera!.stopImageStream();
    }
  }

  // --- TIMER LOGIC ---
  void _startAutoCaptureTimer() {
    if (_countdownTimer != null && _countdownTimer!.isActive) return;
    if (_isBusy) return;

    setState(() {
      _countdownValue = 3;
    });

    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }
      setState(() => _countdownValue--);

      if (_countdownValue <= 0) {
        timer.cancel();
        _verifyOnce(); // Hết giờ -> Gọi hàm xác thực
      }
    });
  }

  void _resetTimer() {
    _countdownTimer?.cancel();
    _countdownTimer = null;
    if (mounted && _countdownValue != 0) {
      setState(() => _countdownValue = 0);
    }
  }

  // --- STREAM PROCESSING ---
  void _processCameraImage(CameraImage image) async {
    if (_isDetecting || _isBusy || _detector == null) return;
    _isDetecting = true;

    try {
      final inputImage = _inputImageFromCameraImage(image, _camera!, _frontCamera!);
      if (inputImage == null) {
        _isDetecting = false;
        return;
      }

      final faces = await _detector!.processImage(inputImage);

      bool valid = false;
      String msg = "";

      if (faces.isEmpty) {
        msg = "Đưa mặt vào khung hình";
      } else if (faces.length > 1) {
        msg = "Chỉ chấp nhận 1 khuôn mặt";
      } else {
        final face = faces.first;

        // Check góc nghiêng (nới lỏng 15 độ)
        if (!_isFrontal(face, deg: 15)) {
          msg = "Hãy nhìn THẲNG vào camera";
        } else {
          // Check vị trí & kích thước (Logic nới lỏng)
          final double w = image.width.toDouble();
          final double h = image.height.toDouble();

          final centerX = face.boundingBox.center.dx;
          final centerY = face.boundingBox.center.dy;

          final relX = centerX / w;
          final relY = centerY / h;

          final double devX = (relX - 0.5).abs();
          final double devY = (relY - 0.5).abs();

          final minSide = math.min(w, h);
          final maxFaceSide = math.max(face.boundingBox.width, face.boundingBox.height);
          final faceRatio = maxFaceSide / minSide;

          // Điều kiện: Lệch < 0.35 và Size từ 0.15 -> 0.95
          bool isCentered = (devX < 0.35) && (devY < 0.35);
          bool isSizeOk = (faceRatio > 0.15) && (faceRatio < 0.95);

          if (!isCentered) {
            msg = "Di chuyển mặt vào CHÍNH GIỮA";
          } else if (faceRatio < 0.15) {
            msg = "Đưa mặt lại GẦN hơn";
          } else if (faceRatio > 0.95) {
            msg = "Đưa mặt ra XA hơn";
          } else {
            valid = true;
          }
        }
      }

      // Logic Đếm ngược
      if (valid) {
        if (!_isBusy) {
          msg = "Giữ yên ${_countdownValue > 0 ? '$_countdownValue' : '3'}s...";
          _startAutoCaptureTimer();
        }
      } else {
        _resetTimer();
      }

      if (mounted) {
        setState(() {
          _faceValid = valid;
          _guideText = msg;
        });
      }
    } catch (e) {
      debugPrint("Detect error: $e");
    } finally {
      _isDetecting = false;
    }
  }

  // --- LOGIC NGHIỆP VỤ (VERIFY) ---
  Future<void> _verifyOnce() async {
    if (_isBusy) return;
    _resetTimer();
    setState(() => _isBusy = true);

    // Dừng stream để lấy resource chụp ảnh tĩnh
    await _stopStream();

    try {
      await Future.delayed(const Duration(milliseconds: 100));

      final shot = await _camera!.takePicture();

      // --- BẮT ĐẦU LOGIC CŨ CỦA BẠN ---
      final input = InputImage.fromFilePath(shot.path);
      final faces = await _detector!.processImage(input);
      if (faces.length != 1) {
        _toast('Cần đúng 1 khuôn mặt (hiện có ${faces.length}).');
        _startStream();
        return;
      }
      final face = faces.first;
      // Vẫn check lại góc nghiêng chặt hơn 1 chút cho chắc ăn
      if (!_isFrontal(face, deg: 15)) {
        _toast('Hãy nhìn THẲNG vào camera.');
        _startStream();
        return;
      }

      final bytes = await shot.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        _toast('Không đọc được ảnh.');
        _startStream();
        return;
      }
      final upright = img.bakeOrientation(decoded);

      // Crop
      final box = face.boundingBox;
      final cx = (box.left + box.right) / 2.0;
      final cy = (box.top + box.bottom) / 2.0;
      final size = math.max(box.width, box.height) * 1.3;

      final x = (cx - size / 2).clamp(0, upright.width - 1).toInt();
      final y = (cy - size / 2).clamp(0, upright.height - 1).toInt();
      final w = math.min(size.toInt(), upright.width - x);
      final h = math.min(size.toInt(), upright.height - y);

      final faceCrop = img.copyCrop(upright, x: x, y: y, width: w, height: h);
      final faceResized = img.copyResize(faceCrop, width: _inW, height: _inH);

      final tensor = _imageToTensor(faceResized);
      final input4d = tensor.reshape([1, _inH, _inW, 3]);

      final output = List.generate(1, (_) => List.filled(_embedLen, 0.0));
      _interpreter!.run(input4d, output);

      final v = List<double>.from(output[0]);
      final norm = math.sqrt(v.fold<double>(0.0, (s, x) => s + x * x));
      final emb = norm > 0 ? v.map((x) => x / norm).toList() : v;

      // Call API Verify
      final res = await http.post(
        Uri.parse('${widget.apiBaseUrl}/api/face/verify'),
        headers: {
          'Authorization': 'Bearer ${widget.accessToken}',
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
        body: jsonEncode({
          'embedding': emb,
          'model': _modelTag,
        }),
      );

      if (res.statusCode != 200) {
        _toast('Verify fail: ${res.statusCode} ${res.body}');
        _startStream();
        return;
      }

      final obj = jsonDecode(res.body) as Map<String, dynamic>;
      final match   = obj['match'] == true;
      final score   = (obj['score'] as num?)?.toDouble();
      final ticket  = obj['ticketId'] as String?;
      final ttlSec  = (obj['ttlSec'] as num?)?.toInt();

      if (match && ticket != null && ttlSec != null) {
        _toast('Xác thực thành công!', success: true);
        if (!mounted) return;
        Navigator.pop(context, {
          'ticketId': ticket,
          'ttlSeconds': ttlSec,
          'score': score,
          'model': _modelTag,
        });
      } else {
        _toast('Gương mặt không khớp. Vui lòng thử lại.');
        _startStream(); // Mở lại cam để thử lại
      }
      // --- KẾT THÚC LOGIC CŨ ---

    } catch (e) {
      _toast('Lỗi: $e');
      _startStream();
    } finally {
      if (mounted) setState(() => _isBusy = false);
    }
  }

  // --- UI ---
  @override
  Widget build(BuildContext context) {
    if (_camera == null || !_camera!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator(color: Colors.white)),
      );
    }

    final size = MediaQuery.of(context).size;
    final scale = 1 / (_camera!.value.aspectRatio * size.aspectRatio);

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Camera Preview
          Transform.scale(
            scale: scale < 1 ? 1/scale : scale,
            child: Center(child: CameraPreview(_camera!)),
          ),

          // 2. Overlay
          CustomPaint(
            size: size,
            painter: FaceOverlayPainter(isValid: _faceValid),
          ),

          // 3. Countdown
          if (_countdownValue > 0)
            Positioned(
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black54,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: Text(
                  "$_countdownValue",
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 60,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),

          // 4. Instructions
          Positioned(
            bottom: 50,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 16),
                  decoration: BoxDecoration(
                    color: _faceValid
                        ? Colors.green.withOpacity(0.8)
                        : Colors.red.withOpacity(0.8),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _isBusy ? "Đang xác thực..." : _guideText,
                    style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
                const SizedBox(height: 20),
                if (_isBusy)
                  const CircularProgressIndicator(color: Colors.white)
              ],
            ),
          ),

          // Back Button
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 10,
            child: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white, size: 28),
              onPressed: () => Navigator.pop(context),
            ),
          )
        ],
      ),
    );
  }

  // --- HELPERS (Giữ nguyên từ trước) ---
  void _toast(String msg, {bool success = false}) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: success ? Colors.green : Colors.redAccent),
    );
  }

  bool _isFrontal(Face f, {double deg = 10}) {
    final yaw = (f.headEulerAngleY ?? 0).abs();
    final pitch = (f.headEulerAngleX ?? 0).abs();
    final roll = (f.headEulerAngleZ ?? 0).abs();
    return yaw <= deg && pitch <= deg && roll <= deg;
  }

  Float32List _imageToTensor(img.Image im) {
    final floats = Float32List(im.width * im.height * 3);
    final rgba = im.getBytes(order: img.ChannelOrder.rgba);
    int src = 0, dst = 0;
    for (int i = 0; i < im.width * im.height; i++) {
      final r = rgba[src];
      final g = rgba[src + 1];
      final b = rgba[src + 2];
      src += 4;
      floats[dst++] = (r - 127.5) / 128.0;
      floats[dst++] = (g - 127.5) / 128.0;
      floats[dst++] = (b - 127.5) / 128.0;
    }
    return floats;
  }

  // FORCE NV21 ON ANDROID
  InputImage? _inputImageFromCameraImage(
      CameraImage image, CameraController controller, CameraDescription camera) {
    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;
    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(sensorOrientation);
    } else if (Platform.isAndroid) {
      var rotationCompensation = _orientations[controller.value.deviceOrientation];
      if (rotationCompensation == null) return null;
      if (camera.lensDirection == CameraLensDirection.front) {
        rotationCompensation = (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation = (sensorOrientation - rotationCompensation + 360) % 360;
      }
      rotation = InputImageRotationValue.fromRawValue(rotationCompensation);
    }
    if (rotation == null) return null;

    InputImageFormat format;
    if (Platform.isAndroid) {
      format = InputImageFormat.nv21;
    } else {
      format = InputImageFormatValue.fromRawValue(image.format.raw) ?? InputImageFormat.nv21;
    }

    if (image.planes.isEmpty) return null;

    return InputImage.fromBytes(
      bytes: _concatenatePlanes(image.planes),
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );
  }

  Uint8List _concatenatePlanes(List<Plane> planes) {
    final allBytes = WriteBuffer();
    for (Plane plane in planes) {
      allBytes.putUint8List(plane.bytes);
    }
    return allBytes.done().buffer.asUint8List();
  }

  static final _orientations = {
    DeviceOrientation.portraitUp: 0,
    DeviceOrientation.landscapeLeft: 90,
    DeviceOrientation.portraitDown: 180,
    DeviceOrientation.landscapeRight: 270,
  };
}

// ==========================================
// 3. PAINTER
// ==========================================
class FaceOverlayPainter extends CustomPainter {
  final bool isValid;
  FaceOverlayPainter({required this.isValid});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2 - 40);
    final radius = size.width * 0.38;

    final pathScreen = Path()..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final pathCircle = Path()..addOval(Rect.fromCircle(center: center, radius: radius));
    final pathOverlay = Path.combine(PathOperation.difference, pathScreen, pathCircle);

    final paintOverlay = Paint()
      ..color = Colors.black.withOpacity(0.85)
      ..style = PaintingStyle.fill;

    canvas.drawPath(pathOverlay, paintOverlay);

    final paintBorder = Paint()
      ..color = isValid ? Colors.greenAccent : Colors.redAccent
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5.0;

    canvas.drawCircle(center, radius, paintBorder);

    if (isValid) {
      final paintGlow = Paint()
        ..color = Colors.greenAccent.withOpacity(0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 15.0
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
      canvas.drawCircle(center, radius, paintGlow);
    }
  }

  @override
  bool shouldRepaint(FaceOverlayPainter oldDelegate) {
    return oldDelegate.isValid != isValid;
  }
}