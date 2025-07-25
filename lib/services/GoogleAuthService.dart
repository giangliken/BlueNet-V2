import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleAuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref("students");

  // Lấy thông tin người dùng hiện tại
  User? get currentUser => _auth.currentUser;

  // Stream theo dõi trạng thái đăng nhập
  Stream<User?> get authStateChanges => _auth.authStateChanges();

  // Đăng nhập bằng Google và kiểm tra email
  Future<AuthResult> signInWithGoogle() async {
    try {
      // Bắt đầu quá trình đăng nhập tương tác
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();

      // Không tiếp tục nếu người dùng hủy đăng nhập
      if (googleUser == null) {
        return AuthResult(
          status: AuthStatus.cancelled,
          message: "Đăng nhập bị hủy bởi người dùng",
        );
      }

      // Lấy thông tin xác thực
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      final String email = googleUser.email;

      // Kiểm tra email trong Firebase Realtime Database
      DatabaseEvent event = await _dbRef.orderByChild("email").equalTo(email).once();
      DataSnapshot snapshot = event.snapshot;

      if (!snapshot.exists) {
        // Đăng xuất khỏi Google vì email không hợp lệ
        await _googleSignIn.signOut();
        return AuthResult(
          status: AuthStatus.unauthorized,
          message: "Email này không được phép đăng nhập vào hệ thống",
        );
      }

      // Lấy dữ liệu user
      Map<dynamic, dynamic> userData = snapshot.value as Map<dynamic, dynamic>;
      Map<String, dynamic> userInfo = userData.values.first.cast<String, dynamic>();

      // Tiếp tục đăng nhập Firebase
      final credential = GoogleAuthProvider.credential(
        accessToken: googleAuth.accessToken,
        idToken: googleAuth.idToken,
      );

      // Đăng nhập vào Firebase Auth
      final userCredential = await _auth.signInWithCredential(credential);

      return AuthResult(
        status: AuthStatus.success,
        userCredential: userCredential,
        userData: userInfo,
      );
    } catch (e) {
      return AuthResult(
        status: AuthStatus.error,
        message: "Lỗi đăng nhập: ${e.toString()}",
      );
    }
  }

  // Đăng xuất
  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
      await _auth.signOut();
    } catch (e) {
      print('Error signing out: $e');
      rethrow;
    }
  }
}

// Enum để xác định trạng thái đăng nhập
enum AuthStatus {
  success,       // Đăng nhập thành công
  unauthorized,  // Email không được phép
  cancelled,     // Người dùng hủy đăng nhập
  error,         // Lỗi khác
}

// Class kết quả để trả về nhiều thông tin hơn
class AuthResult {
  final AuthStatus status;
  final String? message;
  final UserCredential? userCredential;
  final Map<String, dynamic>? userData;

  AuthResult({
    required this.status,
    this.message,
    this.userCredential,
    this.userData,
  });

  bool get isSuccess => status == AuthStatus.success;
}
