import 'dart:convert';
import 'dart:io';

import 'package:bluenet/screens/ForgotPasswordScreen.dart';
import 'package:bluenet/screens/Login.dart';
import 'package:bluenet/screens/student/tkb_tab.dart';
import 'package:bluenet/screens/teacher/diemdanh.dart';
import 'package:bluenet/services/BluetoothService.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:firebase_dynamic_links/firebase_dynamic_links.dart'; // Import Dynamic Links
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
    _initDynamicLinks(); // Gọi sau khi app đã build xong
  }

  Future<void> _initDynamicLinks() async {
    FirebaseDynamicLinks.instance.onLink.listen(
          (PendingDynamicLinkData dynamicLink) async {
        final Uri? deepLink = dynamicLink.link;
        if (deepLink != null) {
          _handlePasswordResetLink(deepLink);
        }
      },
      onError: (error) async {
        print('Dynamic Link Failed: ${error.message}');
      },
    );

    final PendingDynamicLinkData? initialLink =
    await FirebaseDynamicLinks.instance.getInitialLink();
    if (initialLink?.link != null) {
      _handlePasswordResetLink(initialLink!.link!);
    }
  }

  void _handlePasswordResetLink(Uri link) {
    final navigatorKey = MyApp.navigatorKey;
    final String? oobCode = link.queryParameters['oobCode'];
    if (oobCode != null && navigatorKey.currentState != null) {
      navigatorKey.currentState!.push(
        MaterialPageRoute(
          builder: (context) => ResetPasswordScreen(oobCode: oobCode),
        ),
      );
    }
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

