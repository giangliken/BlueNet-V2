import 'package:flutter/material.dart';
import 'package:haptic_feedback/haptic_feedback.dart';

import 'ManHinhChinh.dart';

class AttendanceSuccessScreen extends StatelessWidget {
  final String message;
  final Map<String, dynamic> userData;

  const AttendanceSuccessScreen({super.key, required this.message,required this.userData});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Color(0xFFF3F6F9),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/success.gif',
                height: 110, // tùy size bạn thích
                width: 110,
                fit: BoxFit.cover,
              ),
              SizedBox(height: 24),
              // Text(
              //   'Điểm danh thành công!',
              //   style: TextStyle(
              //     fontSize: 26,
              //     fontWeight: FontWeight.bold,
              //     color: Colors.green[800],
              //   ),
              // ),
              SizedBox(height: 16),
              Text(
                message,
                style: TextStyle(fontSize: 26,color:  Colors.green[800],fontWeight: FontWeight.bold,),
                textAlign: TextAlign.center,
              ),
              SizedBox(height: 36),
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                  foregroundColor: Colors.white,
                  padding: EdgeInsets.symmetric(vertical: 14, horizontal: 24),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: () async {
                  // Quay về màn trước hoặc về trang home
                  await Haptics.vibrate(HapticsType.success);
                  Navigator.of(context).pushAndRemoveUntil(
                    MaterialPageRoute(builder: (context) => T(userData: userData)),
                        (route) => false,
                  );

                },
                icon: Icon(Icons.check),
                label: Text('OK'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
