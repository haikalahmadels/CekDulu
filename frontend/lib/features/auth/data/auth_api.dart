import 'package:dio/dio.dart';

import '../../../core/network/api_error.dart';
import '../../../domain/entities/app_user.dart';

/// API.md §9. Every method throws [ApiError] on failure.
class AuthApi {
  const AuthApi(this._dio);

  final Dio _dio;

  Future<(String token, AppUser user)> login(String email, String password) =>
      _token(
        () => _dio.post(
          '/auth/login',
          data: {'email': email, 'password': password},
        ),
      );

  Future<(String token, AppUser user)> register({
    required String name,
    required String email,
    required String password,
    String? contactPhone,
  }) => _token(
    () => _dio.post(
      '/auth/register',
      data: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': password,
        if (contactPhone != null && contactPhone.isNotEmpty)
          'contact_phone': contactPhone,
      },
    ),
  );

  Future<AppUser> me() => _call(() async {
    final res = await _dio.get<Map<String, dynamic>>('/auth/me');
    return AppUser.fromJson(res.data!['data'] as Map<String, dynamic>);
  });

  Future<void> logout() => _call(() => _dio.post('/auth/logout'));

  Future<void> forgot(String email) =>
      _call(() => _dio.post('/auth/forgot-password', data: {'email': email}));

  Future<void> reset({
    required String email,
    required String token,
    required String password,
  }) => _call(
    () => _dio.post(
      '/auth/reset-password',
      data: {
        'email': email,
        'token': token,
        'password': password,
        'password_confirmation': password,
      },
    ),
  );

  Future<void> deleteAccount(String password) => _call(
    () => _dio.delete(
      '/auth/me',
      data: {'password': password, 'confirmation': 'HAPUS'},
    ),
  );

  Future<(String, AppUser)> _token(
    Future<Response<dynamic>> Function() request,
  ) => _call(() async {
    final data = (await request()).data['data'] as Map<String, dynamic>;
    return (
      data['token'] as String,
      AppUser.fromJson(data['user'] as Map<String, dynamic>),
    );
  });

  Future<T> _call<T>(Future<T> Function() run) async {
    try {
      return await run();
    } catch (e) {
      throw ApiError.from(e);
    }
  }
}
