import 'package:dio/dio.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/storage/secure_storage_service.dart';
import 'models/user_model.dart';

class AuthRepository {
  AuthRepository(this._dio, this._storage);

  final Dio _dio;
  final SecureStorageService _storage;

  Uri googleOAuthUrl({UserRole? role, String? country, String? returnTo}) {
    final query = <String, String>{};
    if (role != null) query['role'] = role.name;
    if (country != null) query['country'] = country;
    if (returnTo != null) query['returnTo'] = returnTo;
    return Uri.parse('${_dio.options.baseUrl}/v1/oauth/google')
        .replace(queryParameters: query.isEmpty ? null : query);
  }

  Future<UserModel> completeGoogleOAuth(String handoffCode) async {
    try {
      final response =
          await _dio.post('/v1/oauth/exchange', data: {'code': handoffCode});
      final loginData = _sessionData(response.data);
      final accessToken = loginData['accessToken'] as String?;
      final refreshToken = loginData['refreshToken'] as String?;
      if (accessToken == null || refreshToken == null) {
        throw const FormatException(
            'The server returned an incomplete OAuth session.');
      }
      await _storage.saveTokens(
          accessToken: accessToken, refreshToken: refreshToken);
      final me = await _dio.get(
        '/auth/me',
        queryParameters: {'_fresh': DateTime.now().microsecondsSinceEpoch},
      );
      return UserModel.fromJson({...loginData, ..._sessionData(me.data)});
    } on DioException catch (e) {
      try {
        await _storage.clearTokens();
      } catch (_) {}
      throw ApiException.fromDioError(e);
    }
  }

  /// Creates the account without issuing a session. The user must verify
  /// their email and then sign in before accessing profile setup.
  Future<void> signUp({
    required String firstName,
    required String lastName,
    required String email,
    required String password,
    required UserRole role,
    String country = 'NG',
    String? returnTo,
  }) async {
    try {
      // POST /auth/register returns only { userId } — no tokens, so
      // there's nothing to store from this call itself.
      await _dio.post('/auth/register', data: {
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'password': password,
        'role': role.name,
        'country': country,
        if (returnTo != null) 'returnTo': returnTo,
      });

      return;
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<void> requestEmailVerification({required String email}) async {
    try {
      await _dio.post('/auth/verify-email', data: {'email': email});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<String> confirmEmailVerification({required String token}) async {
    try {
      final response = await _dio.post('/auth/verify-email/confirm',
          data: {'token': token});
      final data = _sessionData(response.data);
      return data['email'] as String? ?? '';
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post('/auth/login', data: {
        'email': email,
        'password': password,
      });
      final loginData = _sessionData(response.data);

      final accessToken = loginData['accessToken'] as String;
      final refreshToken = loginData['refreshToken'] as String;

      await _storage.saveTokens(
          accessToken: accessToken, refreshToken: refreshToken);

      final me = await _dio.get('/auth/me');
      final profileData = _sessionData(me.data);
      // /auth/me is the source of profile fields; retain session entitlements
      // from login when that endpoint returns only account details.
      final userData = <String, dynamic>{...loginData, ...profileData};
      return UserModel.fromJson(userData);
    } on DioException catch (e) {
      // A token may have been saved before the follow-up /auth/me request
      // failed. Do not leave a half-created session behind after a failed
      // sign-in attempt.
      try {
        await _storage.clearTokens();
      } catch (_) {}
      throw ApiException.fromDioError(e);
    }
  }

  /// The API envelope is `{ status, data: { ... } }`; some older endpoints
  /// return the inner object directly. A nested `user` object is also
  /// accepted while retaining sibling entitlement fields.
  Map<String, dynamic> _sessionData(dynamic responseData) {
    if (responseData is! Map) return const {};
    final root = Map<String, dynamic>.from(responseData);
    final data = root['data'] is Map
        ? Map<String, dynamic>.from(root['data'] as Map)
        : root;
    if (data['user'] is Map) {
      return <String, dynamic>{
        ...data,
        ...Map<String, dynamic>.from(data['user'] as Map),
      };
    }
    return data;
  }

  Future<void> logout() async {
    await _storage.clearTokens();
  }

  Future<void> markAppTutorialComplete() async {
    try {
      await _dio.patch('/auth/tutorial-complete');
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Exchanges the rotating refresh token after billing changes, then reads
  /// /auth/me with the new access token so feature gates update immediately.
  Future<UserModel> refreshSession() async {
    try {
      final refreshToken = await _storage.getRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        throw const FormatException(
            'Your session expired. Please sign in again.');
      }
      final response = await _dio.post('/auth/refresh', data: {
        'refreshToken': refreshToken,
      });
      final session = _sessionData(response.data);
      final accessToken = session['accessToken'] as String?;
      final nextRefreshToken = session['refreshToken'] as String?;
      if (accessToken == null || nextRefreshToken == null) {
        throw const FormatException(
            'The server returned an incomplete session.');
      }
      await _storage.saveTokens(
        accessToken: accessToken,
        refreshToken: nextRefreshToken,
      );
      final me = await _dio.get(
        '/auth/me',
        queryParameters: {'_fresh': DateTime.now().microsecondsSinceEpoch},
      );
      final profile = _sessionData(me.data);
      return UserModel.fromJson({...session, ...profile});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  Future<bool> hasStoredSession() async {
    final accessToken = await _storage.getAccessToken();
    final refreshToken = await _storage.getRefreshToken();
    return (accessToken != null && accessToken.isNotEmpty) ||
        (refreshToken != null && refreshToken.isNotEmpty);
  }

  /// Restores the signed-in user after an app reload. `/auth/me` uses the
  /// shared Dio auth interceptor, which rotates an expired access token with
  /// the persisted refresh token and retries the request.
  Future<UserModel> restoreSession() async {
    try {
      final response = await _dio.get('/auth/me');
      return UserModel.fromJson(_sessionData(response.data));
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Kicks off the reset email. Backend always returns 200 regardless of
  /// whether the email is registered (so it doesn't leak account existence)
  /// — don't branch UI behavior on success/failure here beyond network errors.
  Future<void> requestPasswordReset({required String email}) async {
    try {
      await _dio.post('/auth/forgot-password', data: {'email': email});
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }

  /// Consumes the token from the reset-link email. On success the backend
  /// invalidates the user's refresh token (logs out all devices), so the
  /// caller should route back to login rather than treating this as an
  /// authenticated session.
  Future<void> resetPassword({
    required String token,
    required String newPassword,
  }) async {
    try {
      await _dio.post('/auth/reset-password', data: {
        'token': token,
        'newPassword': newPassword,
      });
    } on DioException catch (e) {
      throw ApiException.fromDioError(e);
    }
  }
}
