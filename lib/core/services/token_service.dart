import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class TokenService {
  TokenService._();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _hotelIdKey = 'hotel_id';
  static const String _roleKey = 'role';
  static const String _staffIdKey = 'staff_id';
  static const String _staffNameKey = 'staff_name';
  static const String _emailKey = 'email';

  static Future<void> saveLoginData({
    required String accessToken,
    required String refreshToken,
    String? hotelId,
    String? role,
  }) async {
    await _storage.write(key: _accessTokenKey, value: accessToken.trim());
    await _storage.write(key: _refreshTokenKey, value: refreshToken.trim());

    if (hotelId != null && hotelId.trim().isNotEmpty) {
      await _storage.write(key: _hotelIdKey, value: hotelId.trim());
    } else {
      await _storage.delete(key: _hotelIdKey);
    }

    if (role != null && role.trim().isNotEmpty) {
      await _storage.write(key: _roleKey, value: role.trim());
    } else {
      await _storage.delete(key: _roleKey);
    }
  }

  static Future<void> saveAccessToken(String accessToken) async {
    await _storage.write(key: _accessTokenKey, value: accessToken.trim());
  }

  static Future<void> saveRefreshToken(String refreshToken) async {
    await _storage.write(key: _refreshTokenKey, value: refreshToken.trim());
  }

  static Future<void> saveExtraUserData({
    String? staffId,
    String? staffName,
    String? email,
  }) async {
    if (staffId != null && staffId.trim().isNotEmpty) {
      await _storage.write(key: _staffIdKey, value: staffId.trim());
    } else {
      await _storage.delete(key: _staffIdKey);
    }

    if (staffName != null && staffName.trim().isNotEmpty) {
      await _storage.write(key: _staffNameKey, value: staffName.trim());
    } else {
      await _storage.delete(key: _staffNameKey);
    }

    if (email != null && email.trim().isNotEmpty) {
      await _storage.write(key: _emailKey, value: email.trim());
    } else {
      await _storage.delete(key: _emailKey);
    }
  }

  static Future<String?> getAccessToken() async {
    final value = await _storage.read(key: _accessTokenKey);
    return value?.trim();
  }

  static Future<String?> getRefreshToken() async {
    final value = await _storage.read(key: _refreshTokenKey);
    return value?.trim();
  }

  static Future<String?> getHotelId() async {
    final value = await _storage.read(key: _hotelIdKey);
    return value?.trim();
  }

  static Future<String?> getRole() async {
    final value = await _storage.read(key: _roleKey);
    return value?.trim();
  }

  static Future<String?> getStaffId() async {
    final value = await _storage.read(key: _staffIdKey);
    return value?.trim();
  }

  static Future<String?> getStaffName() async {
    final value = await _storage.read(key: _staffNameKey);
    return value?.trim();
  }

  static Future<String?> getEmail() async {
    final value = await _storage.read(key: _emailKey);
    return value?.trim();
  }

  static Future<void> clearExtraUserData() async {
    await _storage.delete(key: _staffIdKey);
    await _storage.delete(key: _staffNameKey);
    await _storage.delete(key: _emailKey);
  }

  static Future<void> clearAll() async {
    await _storage.delete(key: _accessTokenKey);
    await _storage.delete(key: _refreshTokenKey);
    await _storage.delete(key: _hotelIdKey);
    await _storage.delete(key: _roleKey);
    await clearExtraUserData();
  }
}