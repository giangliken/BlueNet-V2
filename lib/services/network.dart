import 'package:dio/dio.dart';
import 'auth_interceptor.dart';

final Dio dio = Dio()
  ..interceptors.add(AuthInterceptor(Dio()));
