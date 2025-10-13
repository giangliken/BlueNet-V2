import 'dart:async' show TimeoutException;
import 'dart:convert';
import 'dart:io';
import 'package:device_info_plus/device_info_plus.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter_svg/svg.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bluenet/screens/student/home_screen.dart';
import 'package:bluenet/extensions/snackbar_extension.dart';
import 'package:http/http.dart' as http;
import '../config.dart';
import '../services/GoogleAuthService.dart';
import '../services/TokenService.dart';
import 'ForgotPasswordScreen.dart';


class LoginScreen extends StatefulWidget {
  @override
  _LoginScreenState createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {

  final TextEditingController _mssvController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref('students');
  final GoogleAuthService _googleAuthService = GoogleAuthService();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    _loadUserData();
  }

  Future<void> updateFcmTokenToServer(Map<String, dynamic> userData) async {
    final fcmToken = await FirebaseMessaging.instance.getToken();
    print('FCM ${fcmToken}');
    if (fcmToken != null && userData['accessToken'] != null) {
      final response = await http.post(
        Uri.parse('${AppConfig.apiBaseUrl}/api/update-fcm-token'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${userData['accessToken']}',
        },
        body: jsonEncode({'fcmToken': fcmToken}),
      );
      print('Update FCM token status: ${response.statusCode}');
      print('Response body: ${response.body}');
    }
  }


  //Đăng nhập với tài khoản Google
  Future<void> _loginWithGoogle() async {
    setState(() => _isLoading = true);
    AuthResult result = await _googleAuthService.signInWithGoogleAndApi();
    setState(() => _isLoading = false);

    if (result.isSuccess) {

      // Thêm deviceId vào userData
      String deviceId = await getAndroidId();
      Map<String, dynamic> userData = result.userData!;

      userData['deviceId'] = deviceId;
      await saveTokensToStorage(userData);
      await _saveUserData(result.userData!);
      await updateFcmTokenToServer(userData);

      context.showMessage("Đăng nhập thành công!",isSuccess: true);
      print('UserData: ${result.userData}');
      // Điều hướng vào app
      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => T(userData: userData)),
            (route) => false,
      );
    } else {
      context.showMessage(result.message ?? "Đăng nhập thất bại");
    }
  }



  //Đăng nhập bằng username password
  Future<void> _login() async {
    String mssv = _mssvController.text.trim();
    String password = _passwordController.text.trim();

    if (mssv.isEmpty || password.isEmpty) {
      context.showMessage('Vui lòng nhập MSSV và mật khẩu');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final response = await http.post(
        Uri.parse("${AppConfig.apiBaseUrl}/api/login"),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'username': mssv,
          'password': password,
        }),
      ).timeout(const Duration(seconds: 10));

      print('Body: ${response.body}');

      if (response.statusCode == 200) {
        final json = jsonDecode(response.body);
        final token = json['token'];
        final refreshToken = json['refresh_token'];
        final userData = json['user'];

        userData['accessToken'] = token;
        userData['refreshToken'] = refreshToken;


        // Lấy deviceId
        String deviceId = await getAndroidId();
        userData['deviceId'] = deviceId; // thêm vào userData

        //Lưu token
        await saveTokensToStorage(userData);


        //Optional: lưu userData
        SharedPreferences prefs = await SharedPreferences.getInstance();
        await prefs.setString('refresh_token', refreshToken);
        await prefs.setString('userData', jsonEncode(userData));
        await prefs.setBool('isLoggedIn', true);
        await updateFcmTokenToServer(userData);

        //print('$userData');
        context.showMessage("Đăng nhập thành công!",isSuccess: true);

        // Điều hướng vào app
        Navigator.of(context).pushAndRemoveUntil(
          MaterialPageRoute(builder: (context) => T(userData: userData)),
              (route) => false,
        );
      } else {
        String msg;
        try {
          final errJson = jsonDecode(response.body);
          msg = errJson['message'] ?? 'Đăng nhập thất bại: ${response.statusCode}';
        } catch (e) {
          msg = 'Đăng nhập thất bại: ${response.statusCode}';
        }
        context.showMessage(msg);
      }
    } on TimeoutException catch (_) {
      if (!mounted) return;
      context.showMessage('Máy chủ không phản hồi, vui lòng thử lại sau.');
    } on SocketException catch (_) {
      if (!mounted) return;
      context.showMessage('Không có kết nối mạng hoặc máy chủ bị lỗi.');
    } catch (e) {
      if (!mounted) return;
      context.showMessage('Đã có lỗi xảy ra: $e');
    } finally {
      setState(() => _isLoading = false);
    }
  }

  //Hàm lấy AndroidID
  Future<String> getAndroidId() async {
    DeviceInfoPlugin deviceInfo = DeviceInfoPlugin();
    AndroidDeviceInfo androidInfo = await deviceInfo.androidInfo;
    return androidInfo.id; // Đây là Android ID
  }

  Future<void> _saveUserData(Map<String, dynamic> userData) async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.setString('userData', jsonEncode(userData)); // Chuyển Map thành String
    await prefs.setBool('isLoggedIn', true);
  }

  Future<void> saveTokensToStorage(Map<String, dynamic> userData) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('accessToken', userData['accessToken'] ?? '');
    await prefs.setString('refreshToken', userData['refreshToken'] ?? '');
    await prefs.setString('userData', jsonEncode(userData));
    await prefs.setBool('isLoggedIn', true);
  }


  Future<void> _loadUserData() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    bool isLoggedIn = prefs.getBool('isLoggedIn')?? false;

    if (isLoggedIn) {
      String? userDataString = prefs.getString('userData');
      if (userDataString!= null) {
        Map<String, dynamic> userData = jsonDecode(userDataString);
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(builder: (context) => T(userData: userData)), // Truyền dữ liệu vào T
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      resizeToAvoidBottomInset: true,  // Giúp màn hình không bị tràn khi bàn phím mở
      backgroundColor: Colors.white,
      body: Stack(
        children: [
          SingleChildScrollView(  // Giúp cuộn màn hình khi cần
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start, // Căn lề trái
                children: [
                  Center( // Căn giữa logo
                    child: Image.asset(
                      'assets/images/Logo.png',
                      height: 250,
                      width: 250,
                    ),
                  ),
                  SizedBox(height: 20), // Khoảng cách giữa Logo và Text
                  Text(
                    'TÀI KHOẢN',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                  TextField(
                    controller: _mssvController,
                    //decoration: InputDecoration(labelText: 'Tài khoản'),
                  ),
                  SizedBox(height: 10),
                  Text(
                    'MẬT KHẨU',
                    style: TextStyle(fontSize: 14, color: Colors.black),
                  ),
                  TextField(
                    controller: _passwordController,
                    //decoration: InputDecoration(labelText: 'Mật khẩu'),
                    obscureText: true,
                  ),
                  SizedBox(height: 10),
                  Center(
                    child: _isLoading
                        ? CircularProgressIndicator()
                        : ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.blue,
                        //side: BorderSide(0),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12), // Bo góc 12px
                        ),
                        //minimumSize: Size(250, 60)
                      ),
                      onPressed: _login,
                      child: Text('Đăng nhập',style: TextStyle(fontSize: 14,color: Colors.white),),
                    ),
                  ),
                  SizedBox(height: 10,),
                  Center(
                    child: TextButton(
                      onPressed: (){
                        Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => ForgotPasswordScreen()),
                        );
                      },
                      child: Text('Quên mật khẩu?',style: TextStyle(fontSize: 14,color: Colors.red),),
                    ),
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: Divider(
                          thickness: 1, // Độ dày đường kẻ
                          color: Colors.grey, // Màu của đường kẻ
                        ),
                      ),
                      Padding(
                        padding: EdgeInsets.symmetric(horizontal: 10), // Khoảng cách giữa chữ và đường kẻ
                        child: Text(
                          "Or",
                          style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.black),
                        ),
                      ),
                      Expanded(
                        child: Divider(
                          thickness: 1,
                          color: Colors.grey,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 10,),
                  Center(
                    child: ElevatedButton.icon(
                      onPressed: (){
                        _loginWithGoogle();
                      },
                      icon: SvgPicture.asset(
                        'assets/icons/google-icon.svg',  // Đường dẫn đến file SVG
                        height: 24, // Kích thước icon
                        width: 24,
                      ),
                      label: Text("Tiếp tục với Google"),
                    ),
                  ),
                  SizedBox(height: 40,)
                ],
              ),
            ),
          ),

        ],
      )
    );
  }
}


