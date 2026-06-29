import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:jwt_decode/jwt_decode.dart';
import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/services/token_service.dart';
import 'package:login_page/core/socket/socket_provider.dart';

enum AuthStatus {
  initial,
  loading,
  authenticated,
  unauthenticated,
  error,
}

enum StaffRole {
  waiter,
  kitchen,
  unknown,
}

class AuthState {
  final AuthStatus status;
  final bool isLoading;
  final bool isRefreshing;
  final String? accessToken;
  final String? refreshToken;
  final String? hotelId;
  final String? role;
  final String? staffId;
  final String? staffName;
  final String? email;
  final String? errorMessage;

  const AuthState({
    required this.status,
    required this.isLoading,
    required this.isRefreshing,
    this.accessToken,
    this.refreshToken,
    this.hotelId,
    this.role,
    this.staffId,
    this.staffName,
    this.email,
    this.errorMessage,
  });

  factory AuthState.initial() {
    return const AuthState(
      status: AuthStatus.initial,
      isLoading: false,
      isRefreshing: false,
    );
  }

  bool get isAuthenticated => status == AuthStatus.authenticated;

  StaffRole get staffRole {
    switch (role?.trim().toLowerCase()) {
      case 'waiter':
        return StaffRole.waiter;
      case 'kitchen':
        return StaffRole.kitchen;
      default:
        return StaffRole.unknown;
    }
  }

  AuthState copyWith({
    AuthStatus? status,
    bool? isLoading,
    bool? isRefreshing,
    String? accessToken,
    String? refreshToken,
    String? hotelId,
    String? role,
    String? staffId,
    String? staffName,
    String? email,
    String? errorMessage,
    bool clearError = false,
    bool clearAccessToken = false,
    bool clearRefreshToken = false,
    bool clearHotelId = false,
    bool clearRole = false,
    bool clearStaffId = false,
    bool clearStaffName = false,
    bool clearEmail = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      accessToken: clearAccessToken ? null : (accessToken ?? this.accessToken),
      refreshToken:
          clearRefreshToken ? null : (refreshToken ?? this.refreshToken),
      hotelId: clearHotelId ? null : (hotelId ?? this.hotelId),
      role: clearRole ? null : (role ?? this.role),
      staffId: clearStaffId ? null : (staffId ?? this.staffId),
      staffName: clearStaffName ? null : (staffName ?? this.staffName),
      email: clearEmail ? null : (email ?? this.email),
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authProvider = StateNotifierProvider<AuthController, AuthState>((ref) {
  return AuthController(ref);
});

class AuthController extends StateNotifier<AuthState> {
  AuthController(this.ref) : super(AuthState.initial());

  final Ref ref;
  Completer<bool>? _refreshCompleter;

  Future<void> restoreSession() async {
    if (state.isLoading) return;

    state = state.copyWith(
      status: AuthStatus.loading,
      isLoading: true,
      clearError: true,
    );

    try {
      final accessToken = await TokenService.getAccessToken();
      final refreshToken = await TokenService.getRefreshToken();
      final hotelId = await TokenService.getHotelId();
      final role = await TokenService.getRole();
      final staffId = await TokenService.getStaffId();
      final staffName = await TokenService.getStaffName();
      final email = await TokenService.getEmail();

      final hasAccess = accessToken != null && accessToken.isNotEmpty;
      final hasRefresh = refreshToken != null && refreshToken.isNotEmpty;

      if (!hasAccess && !hasRefresh) {
        state = state.copyWith(
          status: AuthStatus.unauthenticated,
          isLoading: false,
          isRefreshing: false,
          clearError: true,
        );
        return;
      }

      if (hasAccess && !_isExpired(accessToken!)) {
        state = state.copyWith(
          status: AuthStatus.authenticated,
          isLoading: false,
          isRefreshing: false,
          accessToken: accessToken,
          refreshToken: refreshToken,
          hotelId: hotelId,
          role: role,
          staffId: staffId,
          staffName: staffName,
          email: email,
          clearError: true,
        );

        await ref.read(socketProvider.notifier).connectIfAuthenticated();
        return;
      }

      if (hasRefresh) {
        final refreshed = await refreshSession();
        if (refreshed) {
          return;
        }
      }

      await handleSessionExpired(
        message: 'Session expired. Please login again.',
      );
    } catch (_) {
      await handleSessionExpired(
        message: 'Session expired. Please login again.',
      );
    }
  }

  Future<bool> login({
    required String hotelId,
    required String email,
    required String password,
    bool rememberMe = false,
  }) async {
    state = state.copyWith(
      status: AuthStatus.loading,
      isLoading: true,
      isRefreshing: false,
      clearError: true,
    );

    try {
      final cleanHotelId = hotelId.trim();
      final cleanEmail = email.trim().toLowerCase();

      final res = await ApiCall.postJson(
        '/hotel/login',
        {
          'slug': cleanHotelId,
          'email': cleanEmail,
          'password': password,
          'rememberMe': rememberMe,
        },
        requireAuth: false,
        includeHotelId: false,
      );

      final tokens = _extractTokens(res);
      final userData = _extractUserData(res);

      final accessToken = tokens['access_token']?.trim();
      final refreshToken = tokens['refresh_token']?.trim();

      if (accessToken == null || accessToken.isEmpty) {
      throw Exception("Access token missing");
     }

     if (rememberMe && (refreshToken == null || refreshToken.isEmpty)) {
     throw Exception("Refresh token missing");
     }

      final resolvedHotelId = userData['hotel_id'] ?? cleanHotelId;
      final resolvedRole = userData['role'];
      final resolvedStaffId = userData['staff_id'];
      final resolvedStaffName = userData['staff_name'];
      final resolvedEmail = userData['email'] ?? cleanEmail;

     await ApiCall.setAuth(
     token: accessToken,
     hotelId: resolvedHotelId,
     refreshToken: refreshToken,
     role: resolvedRole,
     persist: rememberMe,
    );

      await TokenService.saveExtraUserData(
        staffId: resolvedStaffId,
        staffName: resolvedStaffName,
        email: resolvedEmail,
      );

      state = state.copyWith(
        status: AuthStatus.authenticated,
        isLoading: false,
        isRefreshing: false,
        accessToken: accessToken,
        refreshToken: refreshToken,
        hotelId: resolvedHotelId,
        role: resolvedRole,
        staffId: resolvedStaffId,
        staffName: resolvedStaffName,
        email: resolvedEmail,
        clearError: true,
      );

      await ref.read(socketProvider.notifier).connectIfAuthenticated();
      return true;
    } catch (e) {
      state = state.copyWith(
        status: AuthStatus.error,
        isLoading: false,
        isRefreshing: false,
        errorMessage: e.toString().replaceFirst('Exception: ', ''),
      );
      return false;
    }
  }

  Future<void> logout() async {
    await handleSessionExpired();
  }

  Future<bool> refreshSession() async {
    if (_refreshCompleter != null) {
      return _refreshCompleter!.future;
    }

    _refreshCompleter = Completer<bool>();

    state = state.copyWith(
      isRefreshing: true,
      clearError: true,
    );

    try {
      final refreshToken = await TokenService.getRefreshToken();
      final hotelId = await TokenService.getHotelId();
      final role = await TokenService.getRole();
      final staffId = await TokenService.getStaffId();
      final staffName = await TokenService.getStaffName();
      final email = await TokenService.getEmail();

      if (refreshToken == null || refreshToken.isEmpty) {
        state = state.copyWith(
          isRefreshing: false,
          isLoading: false,
        );
        _refreshCompleter!.complete(false);
        return false;
      }

      final res = await ApiCall.refreshTokenRequest(refreshToken);

      final tokens = _extractTokens(res);
      final newAccessToken = tokens['access_token']?.trim();
      final newRefreshToken =
          (tokens['refresh_token']?.trim().isNotEmpty == true)
              ? tokens['refresh_token']!.trim()
              : refreshToken;

      if (newAccessToken == null || newAccessToken.isEmpty) {
        state = state.copyWith(
          isRefreshing: false,
          isLoading: false,
        );
        _refreshCompleter!.complete(false);
        return false;
      }

      await ApiCall.setAuth(
        token: newAccessToken,
        hotelId: hotelId,
        refreshToken: newRefreshToken,
        role: role,
        persist: true,
      );

      state = state.copyWith(
        status: AuthStatus.authenticated,
        isRefreshing: false,
        isLoading: false,
        accessToken: newAccessToken,
        refreshToken: newRefreshToken,
        hotelId: hotelId,
        role: role,
        staffId: staffId,
        staffName: staffName,
        email: email,
        clearError: true,
      );

      await ref.read(socketProvider.notifier).connectIfAuthenticated();

      _refreshCompleter!.complete(true);
      return true;
    } catch (_) {
      state = state.copyWith(
        isRefreshing: false,
        isLoading: false,
      );
      _refreshCompleter!.complete(false);
      return false;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> handleSessionExpired({String? message}) async {
    await ref.read(socketProvider.notifier).disconnect();
    await ApiCall.clearAuth();

    state = state.copyWith(
      status: AuthStatus.unauthenticated,
      isLoading: false,
      isRefreshing: false,
      clearAccessToken: true,
      clearRefreshToken: true,
      clearHotelId: true,
      clearRole: true,
      clearStaffId: true,
      clearStaffName: true,
      clearEmail: true,
      errorMessage: message,
    );

    await ApiCall.redirectToLogin();
  }

  bool _isExpired(String token) {
    try {
      return Jwt.isExpired(token);
    } catch (_) {
      return true;
    }
  }

  Map<String, String?> _extractTokens(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    final accessToken = _readAny([
      json['access_token'],
      json['token'],
      json['access'],
      data['access_token'],
      data['token'],
      data['access'],
    ]);

    final refreshToken = _readAny([
      json['refresh_token'],
      json['refresh'],
      data['refresh_token'],
      data['refresh'],
    ]);

    return {
      'access_token': accessToken,
      'refresh_token': refreshToken,
    };
  }

  Map<String, String?> _extractUserData(Map<String, dynamic> json) {
    final data = json['data'] is Map<String, dynamic>
        ? json['data'] as Map<String, dynamic>
        : <String, dynamic>{};

    final user = data['user'] is Map<String, dynamic>
        ? data['user'] as Map<String, dynamic>
        : (json['user'] is Map<String, dynamic>
            ? json['user'] as Map<String, dynamic>
            : <String, dynamic>{});

    final hotel = data['hotel'] is Map<String, dynamic>
        ? data['hotel'] as Map<String, dynamic>
        : (json['hotel'] is Map<String, dynamic>
            ? json['hotel'] as Map<String, dynamic>
            : <String, dynamic>{});

    return {
      'hotel_id': _readAny([
        data['hotel_id'],
        json['hotel_id'],
        hotel['id'],
      ]),
      'role': _readAny([
        data['role'],
        json['role'],
        user['role'],
      ]),
      'staff_id': _readAny([
        data['staff_id'],
        json['staff_id'],
        user['id'],
      ]),
      'staff_name': _readAny([
        data['staff_name'],
        json['staff_name'],
        user['full_name'],
      ]),
      'email': _readAny([
        data['email'],
        json['email'],
        user['email'],
      ]),
    };
  }

  String? _readAny(List<dynamic> values) {
    for (final value in values) {
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return null;
  }
}