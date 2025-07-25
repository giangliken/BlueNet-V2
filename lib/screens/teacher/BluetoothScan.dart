import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../../services/BluetoothService.dart';

class Bluetoothscan extends StatefulWidget {
  @override
  _HomeScreenState createState() => _HomeScreenState();
}

class _HomeScreenState extends State<Bluetoothscan> {
  final BluetoothAttendanceService _bluetoothService = BluetoothAttendanceService();
  List<BluetoothDevice> detectedDevices = []; // danh sách thiết bị quét được
  List<String> registeredDevices = []; // danh sách thiết bị đã đăng ký

  @override
  void initState() {
    super.initState();
    _bluetoothService.setOnDeviceFound((List<BluetoothDevice> devices) {
      setState(() {
        detectedDevices = devices; // cập nhật danh sách thiết bị
      });
    });
    // Add this to load the registered devices
    _loadRegisteredDevices();
  }

  // Method to load the registered devices
  _loadRegisteredDevices() async {
    // Code to load the registered devices from your database or local storage
    // For now, assume it's loaded from a hypothetical function
    List<String> registeredDeviceIds = await _loadDeviceIdsFromDatabase();
    setState(() {
      registeredDevices = registeredDeviceIds;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Bluetooth Attendance')),
      body: Column(
        children: [
          SizedBox(height: 20),
          ElevatedButton(
            onPressed: () {
              _bluetoothService.setOnDeviceFound((List<BluetoothDevice> devices) {
                setState(() {
                  detectedDevices = devices;
                });
              });
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Đang quét thiết bị Bluetooth...")),
              );
            },
            child: Text("Quét thiết bị Bluetooth"),
          ),
          SizedBox(height: 10),
          ElevatedButton(
            onPressed: () {
              _bluetoothService.stopScanning();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text("Đã dừng quét Bluetooth")),
              );
            },
            child: Text("Dừng quét"),
          ),
          SizedBox(height: 10),
          Expanded(
            child: ListView.builder(
              itemCount: detectedDevices.length,
              itemBuilder: (context, index) {
                BluetoothDevice device = detectedDevices[index];
                bool isRegistered = registeredDevices.contains(device.id);

                return ListTile(
                  tileColor: isRegistered? Colors.green.withOpacity(0.3) : null,
                  title: Text(device.name.isNotEmpty? device.name : "Không có tên"),
                  subtitle: Text(device.id.toString()),
                  trailing: ElevatedButton(
                    onPressed: () {
                      _bluetoothService.connectToDevice(device);
                    },
                    child: Text("Kết nối"),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<List<String>> _loadDeviceIdsFromDatabase() async {
  // Code to load the registered device IDs from your database
  // For example, if you are using Firebase Realtime Database:
  final ref = FirebaseDatabase.instance.ref('registeredDevices');
  final snapshot = await ref.get();
  if (snapshot.exists) {
    Map data = snapshot.value as Map;
    return data.values.map((e) => e as String).toList();
  } else {
    return [];
  }
}