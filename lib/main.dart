import 'dart:convert';
import 'dart:io';
import 'package:bluenet/screens/Login.dart';
import 'package:bluenet/screens/student/thong_bao_tab.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/student/home_screen.dart';
import 'screens/ResetPasswordScreen.dart';

final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp();
  // Show local notification khi đang ở background
  _showNotification(message.notification?.title ?? '', message.notification?.body ?? '');
}

void _showNotification(String title, String body) async {
  const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
    'your_channel_id',
    'Thông báo',
    importance: Importance.max,
    priority: Priority.high,
  );
  const NotificationDetails notificationDetails = NotificationDetails(android: androidDetails);
  await flutterLocalNotificationsPlugin.show(
    0,
    title,
    body,
    notificationDetails,
  );
}

void main() async {
  HttpOverrides.global = MyHttpOverrides();
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp();
  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);
  const AndroidInitializationSettings initializationSettingsAndroid =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  const InitializationSettings initializationSettings =
  InitializationSettings(android: initializationSettingsAndroid);

  await flutterLocalNotificationsPlugin.initialize(initializationSettings);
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

void listenFCM() {
  FirebaseMessaging.onMessage.listen((RemoteMessage message) {
    if (message.notification != null) {
      _showNotification(
        message.notification!.title ?? '',
        message.notification!.body ?? '',
      );
    }
  });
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
    listenFCM();
    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      // Điều hướng sang màn hình thông báo
      MyApp.navigatorKey.currentState?.push(
        MaterialPageRoute(
          builder: (context) => ThongBaoScreen(userData: widget.userData),
        ),
      );
    });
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

