import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_exception.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/services/token_service.dart';
import 'package:login_page/main.dart';
import 'package:login_page/slug.dart';

class ApiCall {
  ApiCall._();

  static const String baseUrl = 'http://192.168.1.70:4000/api';

  static final Dio _dio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 25),
      headers: const {
        'Accept': 'application/json',
      },
      responseType: ResponseType.json,
    ),
  );

  static final Dio _refreshDio = Dio(
    BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 25),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 25),
      headers: const {
        'Accept': 'application/json',
        'Content-Type': 'application/json',
      },
      responseType: ResponseType.json,
    ),
  );

  static String? _token;
  static String? _hotelId;
  static ProviderContainer? _container;
  static Future<bool>? _refreshFuture;
  static bool _isHandlingRefreshFailure = false;

  static Dio get dio => _dio;

  static void attachContainer(ProviderContainer container) {
    _container = container;
  }

  static Future<void> init() async {
    _token = await TokenService.getAccessToken();
    _hotelId = await TokenService.getHotelId();

    _dio.interceptors.clear();

    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          try {
            final requireAuth = options.extra['requireAuth'] == true;
            final includeHotelId = options.extra['includeHotelId'] != false;

            final token = requireAuth ? await getAccessToken() : null;
            final hotelId = includeHotelId ? await getHotelId() : null;

            options.headers['Accept'] = 'application/json';

            final isFormData = options.data is FormData;
            if (!isFormData && options.method.toUpperCase() != 'GET') {
              options.headers['Content-Type'] = 'application/json';
            }

            if (requireAuth) {
              if (token == null || token.isEmpty) {
                return handler.reject(
                  DioException(
                    requestOptions: options,
                    response: Response(
                      requestOptions: options,
                      statusCode: 401,
                      data: {'message': 'Authentication required'},
                    ),
                    type: DioExceptionType.badResponse,
                  ),
                );
              }

              options.headers['Authorization'] = 'Bearer $token';
            }

            _logRequest(options);
            handler.next(options);
          } catch (e) {
            handler.reject(
              DioException(
                requestOptions: options,
                error: e.toString(),
                type: DioExceptionType.unknown,
              ),
            );
          }
        },
        onResponse: (response, handler) {
          _logResponse(response);
          handler.next(response);
        },
        onError: (error, handler) async {
          final options = error.requestOptions;
          final requireAuth = options.extra['requireAuth'] == true;
          final alreadyRetried = options.extra['retried'] == true;

          if (options.path.contains('/hotel/v1/staff/refresh')) {
            return handler.next(error);
          }

          if (!requireAuth ||
              error.response?.statusCode != 401 ||
              alreadyRetried) {
            return handler.next(error);
          }

          try {
            final refreshed = await _tryRefreshToken();

            if (!refreshed) {
              await _handleRefreshFailure();
              return handler.next(error);
            }

            final newToken = await getAccessToken();
            if (newToken == null || newToken.isEmpty) {
              await _handleRefreshFailure();
              return handler.next(error);
            }

            options.headers['Authorization'] = 'Bearer $newToken';

            final newHotelId = await getHotelId();
            if (newHotelId != null && newHotelId.isNotEmpty) {
              options.headers['x-hotel-id'] = newHotelId;
            }

            options.extra['retried'] = true;

            final retryResponse = await _dio.fetch(options);
            return handler.resolve(retryResponse);
          } catch (_) {
            await _handleRefreshFailure();
            return handler.next(error);
          }
        },
      ),
    );
  }

  static Future<void> setAuth({
  String? token,
  String? hotelId,
  String? refreshToken,
  String? role,
  bool persist = true,
}) async {
  final cleanToken = token?.trim() ?? '';
  final cleanHotelId = hotelId?.trim();
  final cleanRefresh = refreshToken?.trim() ?? '';

  _token = cleanToken;
  _hotelId = cleanHotelId;

  if (cleanToken.isEmpty) {
    await TokenService.clearAll();
    _token = null;
    _hotelId = null;
    return;
  }

  // Remember Me unchecked:
  // keep token only in memory, remove old saved login
  if (!persist) {
    await TokenService.clearAll();
    return;
  }

  // Remember Me checked:
  // refresh token is required for saved login
  if (cleanRefresh.isEmpty) {
    await TokenService.clearAll();
    _token = null;
    _hotelId = null;
    return;
  }

  await TokenService.saveLoginData(
    accessToken: cleanToken,
    refreshToken: cleanRefresh,
    hotelId: cleanHotelId,
    role: role?.trim(),
  );
}

  static Future<void> clearAuth() async {
    _token = null;
    _hotelId = null;
    await TokenService.clearAll();
  }

  static Future<void> redirectToLogin() async {
    final nav = navigatorKey.currentState;
    final context = navigatorKey.currentContext;

    if (nav == null || context == null) return;

    final currentRoute = ModalRoute.of(context);
    final currentName = currentRoute?.settings.name;

    nav.pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const HotelSlugScreen(),
        settings: const RouteSettings(name: 'hotel_slug'),
      ),
      (route) => false,
    );

    if (currentName == 'hotel_slug') return;
  }

  static Future<String?> getAccessToken() async {
    if (_token != null && _token!.isNotEmpty) return _token;
    _token = await TokenService.getAccessToken();
    return _token;
  }

  static Future<String?> getHotelId() async {
    if (_hotelId != null && _hotelId!.isNotEmpty) return _hotelId;
    _hotelId = await TokenService.getHotelId();
    return _hotelId;
  }

  static Future<Map<String, dynamic>> refreshTokenRequest(
    String refreshToken,
  ) async {
    try {
      final response = await _refreshDio.post(
        '/hotel/v1/staff/refresh',
        data: {
          'refresh_token': refreshToken.trim(),
        },
        options: Options(
          headers: const {
            'Accept': 'application/json',
            'Content-Type': 'application/json',
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('Refresh request failed: $e');
    }
  }

  static Future<bool> _tryRefreshToken() async {
    final container = _container;
    if (container == null) return false;

    if (_refreshFuture != null) {
      return _refreshFuture!;
    }

    _refreshFuture = container.read(authProvider.notifier).refreshSession();

    try {
      return await _refreshFuture!;
    } finally {
      _refreshFuture = null;
    }
  }

  static Future<void> _handleRefreshFailure() async {
    if (_isHandlingRefreshFailure) return;
    _isHandlingRefreshFailure = true;

    try {
      final container = _container;

      if (container != null) {
        await container.read(authProvider.notifier).handleSessionExpired(
              message: 'Session expired. Please login again.',
            );
      } else {
        await clearAuth();
        await redirectToLogin();
      }
    } finally {
      _isHandlingRefreshFailure = false;
    }
  }

  static Map<String, dynamic> _normalizeMap(dynamic data) {
    if (data == null) return <String, dynamic>{};

    if (data is Map<String, dynamic>) return data;

    if (data is Map) {
      return data.map((key, value) => MapEntry(key.toString(), value));
    }

    throw  ApiException(
      message: 'Invalid response format.',
    );
  }

  static String _extractErrorMessage(dynamic data) {
    if (data is Map<String, dynamic>) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          data['detail']?.toString() ??
          data['msg']?.toString() ??
          'Request failed.';
    }

    if (data is Map) {
      return data['message']?.toString() ??
          data['error']?.toString() ??
          data['detail']?.toString() ??
          data['msg']?.toString() ??
          'Request failed.';
    }

    if (data is String && data.trim().isNotEmpty) {
      return data.trim();
    }

    return 'Request failed.';
  }

  static ApiException _handleDioError(DioException e) {
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.receiveTimeout ||
        e.type == DioExceptionType.sendTimeout) {
      return ApiException.timeout();
    }

    if (e.type == DioExceptionType.connectionError) {
      return ApiException.network();
    }

    if (e.type == DioExceptionType.cancel) {
      return ApiException.unknown('Request was cancelled.');
    }

    final status = e.response?.statusCode;
    final data = e.response?.data;
    final message = _extractErrorMessage(data);

    if (status == 400) return ApiException.badRequest(message);
    if (status == 401) return ApiException.unauthorized(message);
    if (status == 403) return ApiException.forbidden(message);
    if (status == 404) return ApiException.notFound(message);
    if (status == 422) return ApiException.validation(message);
    if (status != null && status >= 500) return ApiException.server(message);

    return ApiException.unknown(message);
  }

  static void _logRequest(RequestOptions options) {
    print('================ API REQUEST ================');
    print('${options.method} => ${options.baseUrl}${options.path}');

    final safeHeaders = Map<String, dynamic>.from(options.headers);
    if (safeHeaders.containsKey('Authorization')) {
      safeHeaders['Authorization'] = 'Bearer ***';
    }

    print('HEADERS => $safeHeaders');

    if (options.queryParameters.isNotEmpty) {
      print('QUERY => ${options.queryParameters}');
    }

    if (options.data != null) {
      print('BODY => ${options.data}');
    }

    print('============================================');
  }

  static void _logResponse(Response response) {
    print('================ API RESPONSE ===============');
    print(
      '${response.requestOptions.method} => ${response.requestOptions.baseUrl}${response.requestOptions.path}',
    );
    print('STATUS => ${response.statusCode}');
    print('BODY => ${response.data}');
    print('============================================');
  }

  static Future<Map<String, dynamic>> getJson(
    String path, {
    bool requireAuth = true,
    bool includeHotelId = true,
    Map<String, dynamic>? queryParameters,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.get(
        path,
        queryParameters: queryParameters,
        options: Options(
          headers: headers,
          extra: {
            'requireAuth': requireAuth,
            'includeHotelId': includeHotelId,
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('GET request failed: $e');
    }
  }

  static Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool requireAuth = true,
    bool includeHotelId = true,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.post(
        path,
        data: body,
        options: Options(
          headers: headers,
          extra: {
            'requireAuth': requireAuth,
            'includeHotelId': includeHotelId,
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('POST request failed: $e');
    }
  }

  static Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body, {
    bool requireAuth = true,
    bool includeHotelId = true,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.put(
        path,
        data: body,
        options: Options(
          headers: headers,
          extra: {
            'requireAuth': requireAuth,
            'includeHotelId': includeHotelId,
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('PUT request failed: $e');
    }
  }

  static Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool requireAuth = true,
    bool includeHotelId = true,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.patch(
        path,
        data: body,
        options: Options(
          headers: headers,
          extra: {
            'requireAuth': requireAuth,
            'includeHotelId': includeHotelId,
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('PATCH request failed: $e');
    }
  }

  static Future<Map<String, dynamic>> deleteJson(
    String path, {
    Map<String, dynamic>? body,
    bool requireAuth = true,
    bool includeHotelId = true,
    Map<String, String>? headers,
  }) async {
    try {
      final response = await _dio.delete(
        path,
        data: body,
        options: Options(
          headers: headers,
          extra: {
            'requireAuth': requireAuth,
            'includeHotelId': includeHotelId,
          },
        ),
      );

      return _normalizeMap(response.data);
    } on DioException catch (e) {
      throw _handleDioError(e);
    } catch (e) {
      throw ApiException.unknown('DELETE request failed: $e');
    }
  }
}