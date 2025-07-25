import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'dart:async';

class BluetoothAttendanceService {
  StreamSubscription? scanSubscription;
  final List<BluetoothDevice> detectedDevices = [];
  Function(List<BluetoothDevice>)? onDeviceFound; // Callback để cập nhật UI

  void setOnDeviceFound(Function(List<BluetoothDevice>) callback) {
    onDeviceFound = callback;
  }

  void startScanning() {
    detectedDevices.clear();

    // Dừng quét cũ nếu còn đang lắng nghe
    scanSubscription?.cancel();

    scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      bool hasNewDevice = false;
      for (ScanResult result in results) {
        final device = result.device;
        if (!detectedDevices.any((d) => d.id == device.id)) {
          detectedDevices.add(device);
          hasNewDevice = true;
          print("🔍 Tìm thấy: ${device.name} - ${device.id.id}"); // In rõ địa chỉ MAC

        }
      }

      if (hasNewDevice) {
        onDeviceFound?.call(List.from(detectedDevices)); // Gửi bản sao danh sách
      }
    });

    // Bắt đầu quét và dừng sau 30s
    FlutterBluePlus.startScan(timeout: Duration(seconds: 10)).then((_) {
      print("✅ Kết thúc quét Bluetooth.");
      stopScanning(); // Đảm bảo dừng subscription
      onDeviceFound?.call(List.from(detectedDevices));
    });
  }



  void stopScanning() {
    scanSubscription?.cancel();
  }

  Future<void> connectToDevice(BluetoothDevice device) async {
    try {
      await device.connect();
      print("Kết nối thành công với ${device.name}");
    } catch (e) {
      print("Lỗi kết nối: $e");
    }
  }


  Future<List<BluetoothDevice>> scanForDevices() async {
    detectedDevices.clear();

    scanSubscription = FlutterBluePlus.scanResults.listen((results) {
      for (ScanResult result in results) {
        final device = result.device;
        final rssi = result.rssi;
        print(
            'MAC: ${device.remoteId.toString().padRight(20)} '
                'Tên: ${result.advertisementData.localName.padRight(20)} '
                'RSSI: ${rssi.toString().padLeft(4)}'
        );
        if (!detectedDevices.contains(device)) {
          detectedDevices.add(device);
        }
      }
    });

    await FlutterBluePlus.startScan(timeout: Duration(seconds: 10));

    await scanSubscription?.cancel();

    return detectedDevices;
  }

}

