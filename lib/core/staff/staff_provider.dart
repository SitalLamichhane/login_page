import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/* =========================================================
   STAFF NAME (SharedPreferences key: staff_name)
   ========================================================= */

class StaffProfileState {
  final String name;
  final bool isLoading;

  const StaffProfileState({required this.name, required this.isLoading});

  StaffProfileState copyWith({String? name, bool? isLoading}) {
    return StaffProfileState(
      name: name ?? this.name,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class StaffProfileController extends StateNotifier<StaffProfileState> {
  StaffProfileController()
      : super(const StaffProfileState(name: "Staff", isLoading: true));

  static const _kStaffName = "staff_name";

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kStaffName);
    state = state.copyWith(
      name: (saved == null || saved.trim().isEmpty) ? "Staff" : saved.trim(),
      isLoading: false,
    );
  }

  Future<void> setName(String name) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kStaffName, name.trim());
    state = state.copyWith(name: name.trim(), isLoading: false);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kStaffName);
    state = state.copyWith(name: "Staff", isLoading: false);
  }
}

final staffProfileProvider =
    StateNotifierProvider<StaffProfileController, StaffProfileState>(
  (ref) => StaffProfileController(),
);

/* =========================================================
   STAFF AVATAR (SharedPreferences key: profile_image_path)
   ========================================================= */

class StaffAvatarState {
  final String? path;
  final bool isLoading;

  const StaffAvatarState({required this.path, required this.isLoading});

  StaffAvatarState copyWith({String? path, bool? isLoading}) {
    return StaffAvatarState(
      path: path ?? this.path,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class StaffAvatarController extends StateNotifier<StaffAvatarState> {
  StaffAvatarController()
      : super(const StaffAvatarState(path: null, isLoading: true));

  static const _kProfileImagePath = "profile_image_path";

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_kProfileImagePath);
    state = state.copyWith(
      path: (saved == null || saved.trim().isEmpty) ? null : saved.trim(),
      isLoading: false,
    );
  }

  Future<void> setPath(String? path) async {
    final prefs = await SharedPreferences.getInstance();
    if (path == null || path.trim().isEmpty) {
      await prefs.remove(_kProfileImagePath);
      state = state.copyWith(path: null, isLoading: false);
      return;
    }
    await prefs.setString(_kProfileImagePath, path.trim());
    state = state.copyWith(path: path.trim(), isLoading: false);
  }

  Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kProfileImagePath);
    state = state.copyWith(path: null, isLoading: false);
  }
}

final staffAvatarProvider =
    StateNotifierProvider<StaffAvatarController, StaffAvatarState>(
  (ref) => StaffAvatarController(),
);
