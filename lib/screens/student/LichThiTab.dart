import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class LichThiTab extends StatelessWidget{
  final Map<String, dynamic> userData;

  const LichThiTab({Key? key, required this.userData}) : super(key: key);



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        title: const Text(
          'Lịch thi',
          style: TextStyle(fontSize: 22, color: Colors.black, fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20.0), // Khoảng cách với các viền
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Image.asset(
                'assets/images/develop.gif',
                width: 400,
                //height: 200,
              ),
              const SizedBox(height: 16),
              const Text(
                'Chức năng đang được phát triển',
                style: TextStyle(fontSize: 16, color: Colors.black),
              ),
            ],
          ),
        ),
      ),


    );
  }

}