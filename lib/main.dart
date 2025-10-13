import 'dart:convert';
import 'dart:io';

import 'package:bluenet/screens/ForgotPasswordScreen.dart';
import 'package:bluenet/screens/Login.dart';
import 'package:bluenet/screens/student/ThoiKhoaBieuTab.dart';
import 'package:bluenet/screens/teacher/diemdanh.dart';
import 'package:bluenet/services/BluetoothService.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_auth/firebase_auth.dart'; // Import FirebaseAuth
import 'add_du_lieu_test/addLichGiangDay.dart';
import 'screens/student/home_screen.dart';
import 'screens/ResetPasswordScreen.dart'; // Import màn hình đặt lại mật khẩu

void main() async {
  HttpOverrides.global = MyHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  bool isLoggedIn = await _loadUserStatus();
  Map<String, dynamic> userData = {};
  if (isLoggedIn) {
    userData = await _loadUserData();
  }

  runApp(MyApp(isLoggedIn: isLoggedIn, userData: userData));
  //addLopHocSample();
}

class MyHttpOverrides extends HttpOverrides {
  @override
  HttpClient createHttpClient(SecurityContext? context) {
    return super.createHttpClient(context)
      ..badCertificateCallback =
          (X509Certificate cert, String host, int port) => true;
  }
}

Future<bool> _loadUserStatus() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  return prefs.getBool('isLoggedIn') ?? false;
}

Future<Map<String, dynamic>> _loadUserData() async {
  SharedPreferences prefs = await SharedPreferences.getInstance();
  String? userDataString = prefs.getString('userData');
  if (userDataString != null) {
    return jsonDecode(userDataString);
  } else {
    return {};
  }
}


class MyApp extends StatefulWidget {
  final bool isLoggedIn;
  final Map<String, dynamic> userData;
  static final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

  MyApp({required this.isLoggedIn, required this.userData});

  @override
  _MyAppState createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  @override
  void initState() {
    super.initState();
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: MyApp.navigatorKey,
      title: 'My App',
      debugShowCheckedModeBanner: false,
      home: widget.isLoggedIn ? T(userData: widget.userData) : LoginScreen(),
      routes: {
        '/resetPassword': (context) => ResetPasswordScreen(
          oobCode: ModalRoute.of(context)?.settings.arguments as String? ?? '',
        ),
      },
    );
  }
}

