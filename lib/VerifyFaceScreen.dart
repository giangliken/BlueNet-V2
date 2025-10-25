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

class _VerifyFaceScreenState extends State<VerifyFaceScreen> {
  CameraController? _camera;
  tfl.Interpreter? _interpreter;
  FaceDetector? _detector; // nullable để tránh LateInitializationError

  bool _busy = false;
  double? _lastScore;
  String? _ticketId;
  int? _ttlSeconds;

  late int _inW, _inH, _embedLen;
  late String _modelTag;

  @override
  void initState() {
    super.initState();
    _initAll();
  }

  Future<void> _initAll() async {
    try {
      final cams = await availableCameras();
      final front = cams.firstWhere(
            (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cams.first,
      );
      _camera = CameraController(front, ResolutionPreset.medium, enableAudio: false);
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

      final inShape = _interpreter!.getInputTensor(0).shape;
      final outShape = _interpreter!.getOutputTensor(0).shape;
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
      Navigator.pop(context, null);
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
      SnackBar(
        content: Text(msg),
        backgroundColor: success ? Colors.green : Colors.redAccent,
      ),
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
    final rgba = im.getBytes(order: img.ChannelOrder.rgba); // RGBA
    int src = 0, dst = 0;
    for (int i = 0; i < im.width * im.height; i++) {
      final r = rgba[src];
      final g = rgba[src + 1];
      final b = rgba[src + 2];
      src += 4; // skip A
      floats[dst++] = (r - 127.5) / 128.0;
      floats[dst++] = (g - 127.5) / 128.0;
      floats[dst++] = (b - 127.5) / 128.0;
    }
    return floats;
  }

  Future<void> _verifyOnce() async {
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
        _toast('Hãy nhìn THẲNG vào camera (đừng nghiêng/cúi/ngửa).');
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
        return;
      }

      final obj = jsonDecode(res.body) as Map<String, dynamic>;
      final match   = obj['match'] == true;
      final score   = (obj['score'] as num?)?.toDouble();
      final ticket  = obj['ticketId'] as String?;
      final ttlSec  = (obj['ttlSec'] as num?)?.toInt();

      setState(() {
        _lastScore = score;
        _ticketId  = ticket;
        _ttlSeconds = ttlSec;
      });

      if (match && ticket != null && ttlSec != null) {
        _toast('Xác thực thành công score=${(score ?? 0).toStringAsFixed(3)}', success: true);
        if (!mounted) return;
        Navigator.pop(context, {
          'ticketId': ticket,
          'ttlSeconds': ttlSec,
          'score': score,
          'model': _modelTag,
        });
      } else {
        _toast('Gương mặt không khớp với dữ liệu được lưu trên hệ thống');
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
        title: const Text('Xác minh khuôn mặt'),
      ),
      body: ready
          ? Column(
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
          Text(
            'Vui lòng nhìn thẳng và chụp ở nơi đầy đủ ánh sáng',
            textAlign: TextAlign.center,
          ),
          // if (_lastScore != null) ...[
          //   const SizedBox(height: 6),
          //   Text('Score gần nhất: ${_lastScore!.toStringAsFixed(3)}'),
          // ],
          // if (_ticketId != null) ...[
          //   const SizedBox(height: 4),
          //   Text('Ticket: $_ticketId (TTL: ${_ttlSeconds ?? '-'}s)'),
          // ],
          // const Spacer(),
          ElevatedButton.icon(
            onPressed: _busy ? null : _verifyOnce,
            icon: const Icon(Icons.verified),
            label: Text(_busy ? 'Đang xác minh...' : 'Xác minh ngay'),
          ),
          const SizedBox(height: 16),
        ],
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
