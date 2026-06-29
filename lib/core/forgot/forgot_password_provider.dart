import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_call.dart';

final forgotPasswordProvider =
    StateNotifierProvider.autoDispose<ForgotPasswordNotifier, ForgotPasswordState>(
  (ref) => ForgotPasswordNotifier(),
);

class ForgotPasswordState {
  final String email;
  final List<String> otp;
  final bool isSending;
  final bool isVerifying;
  final String? error;
  final int secondsLeft;
  final bool codeSent;
  final String? message;

  const ForgotPasswordState({
    this.email = "",
    this.otp = const ["", "", "", "", "", ""],
    this.isSending = false,
    this.isVerifying = false,
    this.error,
    this.secondsLeft = 0,
    this.codeSent = false,
    this.message,
  });

  bool get isExpired => secondsLeft <= 0 && codeSent;
  bool get canResend => isExpired || !codeSent;
  bool get isOtpComplete => otp.every((e) => e.isNotEmpty);

  String get timerText {
    final m = (secondsLeft ~/ 60).toString().padLeft(2, '0');
    final s = (secondsLeft % 60).toString().padLeft(2, '0');
    return "$m:$s";
  }

  ForgotPasswordState copyWith({
    String? email,
    List<String>? otp,
    bool? isSending,
    bool? isVerifying,
    String? error,
    int? secondsLeft,
    bool? codeSent,
    String? message,
    bool clearError = false,
    bool clearMessage = false,
  }) {
    return ForgotPasswordState(
      email: email ?? this.email,
      otp: otp ?? this.otp,
      isSending: isSending ?? this.isSending,
      isVerifying: isVerifying ?? this.isVerifying,
      error: clearError ? null : error,
      secondsLeft: secondsLeft ?? this.secondsLeft,
      codeSent: codeSent ?? this.codeSent,
      message: clearMessage ? null : message,
    );
  }
}

class ForgotPasswordNotifier extends StateNotifier<ForgotPasswordState> {
  ForgotPasswordNotifier() : super(const ForgotPasswordState());

  Timer? _timer;

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void setEmail(String v) {
    state = state.copyWith(
      email: v.trim(),
      clearError: true,
      clearMessage: true,
    );
  }

  void setOtp(int index, String v) {
    if (index < 0 || index >= state.otp.length) return;

    final clean = v.trim();
    final list = [...state.otp];
    list[index] = clean;

    state = state.copyWith(
      otp: list,
      clearError: true,
      clearMessage: true,
    );
  }

  void clearOtp() {
    state = state.copyWith(
      otp: const ["", "", "", "", "", ""],
      clearError: true,
      clearMessage: true,
    );
  }

  Future<void> sendCode() async {
    if (state.email.isEmpty) {
      state = state.copyWith(error: "Email is required");
      return;
    }

    state = state.copyWith(
      isSending: true,
      clearError: true,
      clearMessage: true,
    );

    try {
      final res = await ApiCall.postJson(
        '/hotel/v1/staff/forgot-password/send-code',
        {
          'email': state.email,
        },
        requireAuth: false,
        includeHotelId: false,
      );

      final message = _readMessage(res) ?? 'Verification code sent successfully.';
      final expiresIn = _readExpiresIn(res) ?? 120;

      state = state.copyWith(
        isSending: false,
        codeSent: true,
        secondsLeft: expiresIn,
        otp: const ["", "", "", "", "", ""],
        message: message,
        clearError: true,
      );

      _startTimer();
    } catch (e) {
      state = state.copyWith(
        isSending: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        clearMessage: true,
      );
    }
  }

  void _startTimer() {
    _timer?.cancel();

    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (state.secondsLeft <= 1) {
        t.cancel();
        state = state.copyWith(secondsLeft: 0);
      } else {
        state = state.copyWith(secondsLeft: state.secondsLeft - 1);
      }
    });
  }

  Future<bool> verifyCode() async {
    if (state.email.isEmpty) {
      state = state.copyWith(error: "Email is required");
      return false;
    }

    if (!state.isOtpComplete) {
      state = state.copyWith(error: "Enter full 6-digit code");
      return false;
    }

    if (state.isExpired) {
      state = state.copyWith(error: "Code expired. Please resend.");
      return false;
    }

    state = state.copyWith(
      isVerifying: true,
      clearError: true,
      clearMessage: true,
    );

    try {
      final code = state.otp.join();

      final res = await ApiCall.postJson(
        '/hotel/v1/staff/forgot-password/verify-code',
        {
          'email': state.email,
          'otp': code,
        },
        requireAuth: false,
        includeHotelId: false,
      );

      final ok = _readOk(res);
      final message = _readMessage(res) ?? 'Code verified successfully.';

      if (!ok) {
        state = state.copyWith(
          isVerifying: false,
          error: message,
        );
        return false;
      }

      state = state.copyWith(
        isVerifying: false,
        message: message,
        clearError: true,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isVerifying: false,
        error: e.toString().replaceFirst('Exception: ', ''),
        clearMessage: true,
      );
      return false;
    }
  }

  bool _readOk(Map<String, dynamic> json) {
    final status = json['status']?.toString().toLowerCase();
    final ok = json['ok'];

    if (ok is bool) return ok;
    if (status == 'success') return true;
    if (status == 'ok') return true;

    final data = json['data'];
    if (data is Map<String, dynamic> && data['ok'] is bool) {
      return data['ok'] as bool;
    }

    return false;
  }

  String? _readMessage(Map<String, dynamic> json) {
    final direct = json['message'];
    if (direct != null && direct.toString().trim().isNotEmpty) {
      return direct.toString().trim();
    }

    final data = json['data'];
    if (data is Map<String, dynamic>) {
      final nested = data['message'];
      if (nested != null && nested.toString().trim().isNotEmpty) {
        return nested.toString().trim();
      }
    }

    return null;
  }

  int? _readExpiresIn(Map<String, dynamic> json) {
    final direct = json['expires_in'] ?? json['expiresIn'] ?? json['ttl'];

    if (direct is int) return direct;
    if (direct is String) return int.tryParse(direct);

    final data = json['data'];
    if (data is Map<String, dynamic>) {
      final nested = data['expires_in'] ?? data['expiresIn'] ?? data['ttl'];
      if (nested is int) return nested;
      if (nested is String) return int.tryParse(nested);
    }

    return null;
  }
}