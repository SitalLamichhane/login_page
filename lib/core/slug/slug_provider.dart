import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:login_page/core/api/api_call.dart';

final hotelSlugProvider = StateProvider<String>((ref) => "");

class HotelInfo {
  final String id;
  final String slug;
  final String name;
  final String status;
  final String type;

  const HotelInfo({
    required this.id,
    required this.slug,
    required this.name,
    required this.status,
    required this.type,
  });

  HotelInfo copyWith({
    String? id,
    String? slug,
    String? name,
    String? status,
    String? type,
  }) {
    return HotelInfo(
      id: id ?? this.id,
      slug: slug ?? this.slug,
      name: name ?? this.name,
      status: status ?? this.status,
      type: type ?? this.type,
    );
  }
}

final hotelInfoProvider = StateProvider<HotelInfo?>((ref) => null);

class SlugCheckState {
  final bool isLoading;
  final Map<String, dynamic>? response;
  final String? error;
  final HotelInfo? hotelInfo;

  const SlugCheckState({
    required this.isLoading,
    required this.response,
    required this.error,
    required this.hotelInfo,
  });

  factory SlugCheckState.initial() => const SlugCheckState(
        isLoading: false,
        response: null,
        error: null,
        hotelInfo: null,
      );

  SlugCheckState copyWith({
    bool? isLoading,
    Map<String, dynamic>? response,
    String? error,
    HotelInfo? hotelInfo,
    bool clearResponse = false,
    bool clearError = false,
    bool clearHotelInfo = false,
  }) {
    return SlugCheckState(
      isLoading: isLoading ?? this.isLoading,
      response: clearResponse ? null : (response ?? this.response),
      error: clearError ? null : (error ?? this.error),
      hotelInfo: clearHotelInfo ? null : (hotelInfo ?? this.hotelInfo),
    );
  }

  bool get ok => response?["ok"] == true;
  bool get exists => response?["exists"] == true;

  Map<String, dynamic>? get hotel {
    final h = response?["hotel"];
    return h is Map<String, dynamic> ? h : null;
  }

  String? get hotelSlug => hotelInfo?.slug ?? hotel?["slug"]?.toString();
  String? get hotelName => hotelInfo?.name ?? hotel?["name"]?.toString();
  String? get hotelId => hotelInfo?.id ?? hotel?["id"]?.toString();
}

class SlugCheckNotifier extends StateNotifier<SlugCheckState> {
  final Ref ref;

  SlugCheckNotifier(this.ref) : super(SlugCheckState.initial());

  static const _kHotelId = "hotel_id";
  static const _kHotelSlug = "hotel_slug";
  static const _kHotelName = "hotel_name";

  Future<void> restoreSavedHotel() async {
    final prefs = await SharedPreferences.getInstance();

    final savedId = (prefs.getString(_kHotelId) ?? "").trim();
    final savedSlug = (prefs.getString(_kHotelSlug) ?? "").trim();
    final savedName = (prefs.getString(_kHotelName) ?? "").trim();

    if (savedId.isEmpty || savedSlug.isEmpty) {
      ref.read(hotelSlugProvider.notifier).state = "";
      ref.read(hotelInfoProvider.notifier).state = null;
      state = SlugCheckState.initial();
      return;
    }

    final info = HotelInfo(
      id: savedId,
      slug: savedSlug,
      name: savedName,
      status: "",
      type: "",
    );

    ref.read(hotelSlugProvider.notifier).state = savedSlug;
    ref.read(hotelInfoProvider.notifier).state = info;

    state = state.copyWith(
      hotelInfo: info,
      clearError: true,
    );
  }

  Future<void> _saveHotelInfo(HotelInfo info) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_kHotelId, info.id);
    await prefs.setString(_kHotelSlug, info.slug);
    await prefs.setString(_kHotelName, info.name);

    ref.read(hotelSlugProvider.notifier).state = info.slug;
    ref.read(hotelInfoProvider.notifier).state = info;
  }

  Future<void> clearSavedHotel() async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.remove(_kHotelId);
    await prefs.remove(_kHotelSlug);
    await prefs.remove(_kHotelName);

    ref.read(hotelSlugProvider.notifier).state = "";
    ref.read(hotelInfoProvider.notifier).state = null;
    state = SlugCheckState.initial();
  }

  Future<SlugCheckState> checkSlug(String slug) async {
    final s = slug.trim().toLowerCase();

    if (s.isEmpty) {
      state = state.copyWith(
        isLoading: false,
        error: "Slug is required",
        clearResponse: true,
        clearHotelInfo: true,
      );
      return state;
    }

    state = state.copyWith(
      isLoading: true,
      clearError: true,
    );

    try {
      final encodedSlug = Uri.encodeComponent(s);

      final decoded = await ApiCall.getJson(
        "/hotel/exists/$encodedSlug",
        requireAuth: false,
        includeHotelId: false,
      );

      final hotelMap = decoded["hotel"];
      final hotel =
          hotelMap is Map<String, dynamic> ? hotelMap : <String, dynamic>{};

      final exists = decoded["exists"] == true;

      if (!exists || hotel.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          response: decoded,
          error: "Hotel not found",
          clearHotelInfo: true,
        );
        return state;
      }

      final resolvedId = (hotel["id"] ?? "").toString().trim();
      final resolvedSlug = (hotel["slug"] ?? s).toString().trim().toLowerCase();
      final resolvedName = (hotel["name"] ?? "").toString().trim();

      if (resolvedId.isEmpty) {
        state = state.copyWith(
          isLoading: false,
          response: decoded,
          error: "Hotel ID not found",
          clearHotelInfo: true,
        );
        return state;
      }

      final info = HotelInfo(
  id: resolvedId,
  slug: resolvedSlug,
  name: resolvedName,
  status: (hotel["subscription_status"] ?? hotel["status"] ?? "")
      .toString()
      .trim(),
  type: (hotel["type"] ?? hotel["hotel_type"] ?? "Cafe")
      .toString()
      .trim(),
);

      await _saveHotelInfo(info);

      state = state.copyWith(
        isLoading: false,
        response: decoded,
        error: null,
        hotelInfo: info,
      );

      return state;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        error: e.toString().replaceFirst("Exception: ", ""),
        clearResponse: true,
        clearHotelInfo: true,
      );
      return state;
    }
  }

  void clear() {
    ref.read(hotelSlugProvider.notifier).state = "";
    ref.read(hotelInfoProvider.notifier).state = null;
    state = SlugCheckState.initial();
  }
}

final slugCheckProvider =
    StateNotifierProvider<SlugCheckNotifier, SlugCheckState>(
  (ref) => SlugCheckNotifier(ref),
);