import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:login_page/core/api/api_call.dart';

class UserProfile {
  final String name;
  final String username;
  final String email;
  final String phone;
  final String role;
  final String hotelName;
  final String? profileImage;

  const UserProfile({
    required this.name,
    required this.username,
    required this.email,
    required this.phone,
    required this.role,
    required this.hotelName,
    required this.profileImage,
  });

  UserProfile copyWith({
    String? name,
    String? username,
    String? email,
    String? phone,
    String? role,
    String? hotelName,
    String? profileImage,
  }) {
    return UserProfile(
      name: name ?? this.name,
      username: username ?? this.username,
      email: email ?? this.email,
      phone: phone ?? this.phone,
      role: role ?? this.role,
      hotelName: hotelName ?? this.hotelName,
      profileImage: profileImage ?? this.profileImage,
    );
  }

  factory UserProfile.fromApi(Map<String, dynamic> staff) {
    final rawProfileImg = staff['profile_image'];
    final String? profileImage = rawProfileImg == null
        ? null
        : rawProfileImg.toString().trim().isEmpty
            ? null
            : rawProfileImg.toString().trim();

    return UserProfile(
      name: (staff['full_name'] ?? 'Staff').toString().trim(),
      username:
          (staff['staff_code'] ?? staff['role'] ?? 'staff').toString().trim(),
      email: (staff['email'] ?? '').toString().trim(),
      phone: (staff['phone_number'] ?? '').toString().trim(),
      role: (staff['role'] ?? 'staff').toString().trim(),
      hotelName: (staff['hotel_name'] ?? '').toString().trim(),
      profileImage: profileImage,
    );
  }

  factory UserProfile.fromPrefs(SharedPreferences prefs) {
    final savedImage = prefs.getString(_ProfileKeys.profileImage);

    return UserProfile(
      name: prefs.getString(_ProfileKeys.profileName) ?? 'Staff',
      username: prefs.getString(_ProfileKeys.profileUsername) ?? 'staff',
      email: prefs.getString(_ProfileKeys.profileEmail) ?? '',
      phone: prefs.getString(_ProfileKeys.profilePhone) ?? '',
      role: prefs.getString(_ProfileKeys.profileRole) ?? 'staff',
      hotelName: prefs.getString(_ProfileKeys.profileHotelName) ?? '',
      profileImage: (savedImage == null || savedImage.trim().isEmpty)
          ? null
          : savedImage,
    );
  }
}

class _ProfileKeys {
  static const profileName = 'profile_name';
  static const profileUsername = 'profile_username';
  static const profileEmail = 'profile_email';
  static const profilePhone = 'profile_phone';
  static const profileRole = 'profile_role';
  static const profileHotelName = 'profile_hotel_name';
  static const profileImage = 'profile_image';
}

class ProfileState {
  final bool isLoading;
  final UserProfile profile;
  final String? error;

  const ProfileState({
    required this.isLoading,
    required this.profile,
    this.error,
  });

  ProfileState copyWith({
    bool? isLoading,
    UserProfile? profile,
    String? error,
    bool clearError = false,
  }) {
    return ProfileState(
      isLoading: isLoading ?? this.isLoading,
      profile: profile ?? this.profile,
      error: clearError ? null : (error ?? this.error),
    );
  }
}

class ProfileController extends StateNotifier<ProfileState> {
  ProfileController()
      : super(
          const ProfileState(
            isLoading: true,
            error: null,
            profile: UserProfile(
              name: 'Staff',
              username: 'staff',
              email: '',
              phone: '',
              role: 'staff',
              hotelName: '',
              profileImage: null,
            ),
          ),
        ) {
    Future.microtask(load);
  }

  SharedPreferences? _prefs;

  Future<SharedPreferences> _getPrefs() async {
    _prefs ??= await SharedPreferences.getInstance();
    return _prefs!;
  }

  Future<void> _saveProfileToPrefs(UserProfile profile) async {
    final prefs = await _getPrefs();
    await prefs.setString(_ProfileKeys.profileName, profile.name);
    await prefs.setString(_ProfileKeys.profileUsername, profile.username);
    await prefs.setString(_ProfileKeys.profileEmail, profile.email);
    await prefs.setString(_ProfileKeys.profilePhone, profile.phone);
    await prefs.setString(_ProfileKeys.profileRole, profile.role);
    await prefs.setString(_ProfileKeys.profileHotelName, profile.hotelName);
    await prefs.setString(_ProfileKeys.profileImage, profile.profileImage ?? '');
  }

  Map<String, dynamic>? _extractStaff(dynamic decoded) {
    if (decoded is! Map) return null;

    final map = Map<String, dynamic>.from(decoded);

    if (map['staff'] is Map) {
      return Map<String, dynamic>.from(map['staff']);
    }

    if (map['data'] is Map) {
      return Map<String, dynamic>.from(map['data']);
    }

    if (map.containsKey('full_name') || map.containsKey('staff_code')) {
      return map;
    }

    return null;
  }

  Future<void> load() async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    final prefs = await _getPrefs();

    try {
      final decoded = await ApiCall.getJson('/hotel/v1/staff/me');
      debugPrint('PROFILE RESPONSE => $decoded');

      final staff = _extractStaff(decoded);
      if (staff == null) {
        throw Exception('Profile data not found');
      }

      final profile = UserProfile.fromApi(staff);
      await _saveProfileToPrefs(profile);

      state = state.copyWith(
        isLoading: false,
        profile: profile,
        clearError: true,
      );
    } catch (e, stack) {
      debugPrint('PROFILE LOAD ERROR => $e');
      debugPrintStack(stackTrace: stack);

      final fallback = UserProfile.fromPrefs(prefs);

      state = state.copyWith(
        isLoading: false,
        profile: fallback,
        error: e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }
}

final profileProvider =
    StateNotifierProvider<ProfileController, ProfileState>((ref) {
  return ProfileController();
});