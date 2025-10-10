import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../config.dart';

class AuthInterceptor extends Interceptor {
  final Dio dio;

  AuthInterceptor(this.dio);

  @override
  void onRequest(RequestOptions options, RequestInterceptorHandler handler) async {
    final prefs = await SharedPreferences.getInstance();
    final accessToken = prefs.getString('accessToken');
    //print('[AuthInterceptor] onRequest: accessToken=$accessToken');
    if (accessToken != null && accessToken.isNotEmpty) {
      options.headers['Authorization'] = 'Bearer $accessToken';
    }
    handler.next(options);
  }

  @override
  void onError(DioError err, ErrorInterceptorHandler handler) async {
    // Nếu accessToken hết hạn => bị trả về 401
    if (err.response?.statusCode == 401) {
      final prefs = await SharedPreferences.getInstance();
      final refreshToken = prefs.getString('refreshToken');
      if (refreshToken != null && refreshToken.isNotEmpty) {
        try {
          // Gọi API refresh token
          final response = await dio.post(
            '${AppConfig.apiBaseUrl}/api/refresh-token',
            data: {'refreshToken': refreshToken},
            options: Options(headers: {'Content-Type': 'application/json'}),
          );
          if (response.statusCode == 200) {
            final newToken = response.data['token'];
            final newRefreshToken = response.data['refresh_token'];
            // Lưu lại token mới
            await prefs.setString('accessToken', newToken);
            await prefs.setString('refreshToken', newRefreshToken);

            // Retry lại request cũ với token mới
            final RequestOptions requestOptions = err.requestOptions;
            requestOptions.headers['Authorization'] = 'Bearer $newToken';
            final retryResponse = await dio.fetch(requestOptions);
            return handler.resolve(retryResponse);
          }
        } catch (e) {
          // Nếu không refresh được nữa, logout user
          await prefs.remove('accessToken');
          await prefs.remove('refreshToken');
          // TODO: chuyển về màn login (tùy app bạn handle)
        }
      }
    }
    handler.next(err);
  }
}
