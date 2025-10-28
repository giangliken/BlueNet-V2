import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:image/image.dart' as img;
import 'package:http/http.dart' as http;
import 'package:tflite_flutter/tflite_flutter.dart' as tfl;

const String kModelAsset = 'assets/models/facenet_512.tflite';

class FaceStatus {
  final bool enrolled;
  final String? model;
  final int count;
  final int max;
  FaceStatus({
    required this.enrolled,
    this.model,
    required this.count,
    required this.max,
  });

  factory FaceStatus.fromJson(Map<String, dynamic> j) => FaceStatus(
    enrolled: j['enrolled'] == true,
    model: j['model'] as String?,
    count: (j['count'] ?? 0) as int,
    max: (j['max'] ?? 0) as int,
  );
}

class FaceApi {
  final String baseUrl;
  final String token;
  FaceApi(this.baseUrl, this.token);

  Future<FaceStatus> getStatus() async {
    final res = await http.get(
      Uri.parse('$baseUrl/api/face/status'),
      headers: {
        'Authorization': 'Bearer $token',
        'Accept': 'application/json',
      },
    );
    if (res.statusCode != 200) {
      throw Exception('status ${res.statusCode}: ${res.body}');
    }
    return FaceStatus.fromJson(jsonDecode(res.body));
  }
}

class EnrollFaceScreen extends StatefulWidget {
  final String apiBaseUrl;
  final String accessToken;

  const EnrollFaceScreen({
    super.key,
    required this.apiBaseUrl,
    required this.accessToken,
  });

  @override
  State<EnrollFaceScreen> createState() => _EnrollFaceScreenState();
}

class _EnrollFaceScreenState extends State<EnrollFaceScreen> {
  CameraController? _camera;
  tfl.Interpreter? _interpreter;
  FaceDetector? _detector;

  bool _busy = false;
  List<double>? _embedding;

  late int _inW, _inH, _embedLen;
  late String _modelTag;

  @override
  void initState() {
    super.initState();
    _precheckThenInit();
  }

  Future<void> _precheckThenInit() async {
    try {
      final st = await FaceApi(widget.apiBaseUrl, widget.accessToken).getStatus();
      if (st.enrolled) {
        if (!mounted) return;
        Navigator.pop(context, true);
        return;
      }
    } catch (_) {}
    await _initAll();
  }

  Future<void> _initAll() async {
    try {
      final cams = await availableCameras();
      final front = cams.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      _camera = CameraController(
        front,
        ResolutionPreset.high,
        enableAudio: false,
      );
      await _camera!.initialize();

      _detector = FaceDetector(
        options: FaceDetectorOptions(
          performanceMode: FaceDetectorMode.accurate,
          enableLandmarks: true,
          enableContours: false,
        ),
      );

      _interpreter = await tfl.Interpreter.fromAsset(
        kModelAsset,
        options: tfl.InterpreterOptions()..threads = 2,
      );

      final inShape = _interpreter!.getInputTensor(0).shape; // [1,H,W,3]
      final outShape = _interpreter!.getOutputTensor(0).shape; // [1,D]
      if (inShape.length != 4 || inShape.last != 3) {
        throw 'Model input không phải NHWC (...,H,W,3). Vui lòng dùng bản TFLite NHWC.';
      }

      _inH = inShape[1];
      _inW = inShape[2];
      _embedLen = outShape.last;
      _modelTag = 'FaceNet-${_inW}x${_inH}-${_embedLen}d';

      if (!mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      _toast('Không khởi tạo được camera/model: $e');
      Navigator.pop(context, false);
    }
  }

  @override
  void dispose() {
    _detector?.close();
    _interpreter?.close();
    _camera?.dispose();
    super.dispose();
  }

  void _toast(String msg, {bool success = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(msg), backgroundColor: success ? Colors.green : Colors.redAccent),
    );
  }

  bool _isFrontal(Face f, {double deg = 7}) {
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

  Future<void> _captureAndEnroll() async {
    if (_busy || _camera == null || !_camera!.value.isInitialized || _detector == null) return;
    setState(() => _busy = true);

    try {
      final shot = await _camera!.takePicture();

      final input = InputImage.fromFilePath(shot.path);
      final faces = await _detector!.processImage(input);
      if (faces.length != 1) {
        _toast('Cần đúng 1 khuôn mặt (hiện có ${faces.length}).');
        return;
      }
      final face = faces.first;
      if (!_isFrontal(face)) {
        _toast('Hãy nhìn THẲNG vào camera, giữ đầu không nghiêng.');
        return;
      }

      final bytes = await shot.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) {
        _toast('Không đọc được ảnh.');
        return;
      }
      final upright = img.bakeOrientation(decoded);

      final box = face.boundingBox;
      final cx = (box.left + box.right) / 2.0;
      final cy = (box.top + box.bottom) / 2.0;
      final size = math.max(box.width, box.height) * 1.2;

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
      _embedding = norm > 0 ? v.map((x) => x / norm).toList() : v;

      if (_embedding == null) {
        _toast('Không tạo được embedding.');
        return;
      }

      final embeddings = [_embedding!, _embedding!];
      final res = await http.post(
        Uri.parse('${widget.apiBaseUrl}/api/face/register'),
        headers: {
          'Authorization': 'Bearer ${widget.accessToken}',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'embeddings': embeddings,
          'model': _modelTag,
        }),
      );

      if (res.statusCode == 200) {
        _toast('Đăng ký khuôn mặt thành công!', success: true);
        if (!mounted) return;
        Navigator.pop(context, true);
      } else {
        _toast('Đăng ký thất bại: ${res.statusCode} ${res.body}');
      }
    } catch (e) {
      _toast('Lỗi: $e');
    } finally {
      setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ready = _camera != null && _camera!.value.isInitialized && _interpreter != null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Đăng ký khuôn mặt'),
        automaticallyImplyLeading: false,
      ),
      body: ready
          ? SafeArea(
        child: Column(
          children: [
            Expanded(
              child: LayoutBuilder(
                builder: (_, c) {
                  final ps = _camera!.value.previewSize!;
                  final aspect = ps.height / ps.width;
                  final w = c.maxWidth;
                  //final h = math.min(w * aspect, c.maxHeight);
                  return Center(
                    child: SizedBox(
                      width: w,
                      height: 500,
                      child: CameraPreview(_camera!),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                'Vui lòng chụp ảnh ở nơi đầy đủ ánh sáng để tăng độ chính xác',
                textAlign: TextAlign.center,
              ),
            ),
            const SizedBox(height: 8),
            Chip(label: Text(_embedding != null ? 'Đã chụp 1 mẫu ✓' : 'Chưa chụp')),

            SafeArea(
              top: false,
              minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: _busy ? null : _captureAndEnroll,
                  icon: const Icon(Icons.camera_alt),
                  label: Text(_busy ? 'Đang xử lý...' : 'Chụp & đăng ký'),
                ),
              ),
            ),
          ],
        ),
      )
          : const Center(
        child: Padding(
          padding: EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              CircularProgressIndicator(),
              SizedBox(height: 12),
              Text('Đang chuẩn bị camera & model...'),
            ],
          ),
        ),
      ),
    );
  }
}
