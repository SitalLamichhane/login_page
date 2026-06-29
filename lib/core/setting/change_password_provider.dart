// change_password_provider.dart

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/api/api_exception.dart';

class ChangePasswordState {
  final String current;
  final String newPass;
  final String confirm;

  final String? currentErr;
  final String? newErr;
  final String? confirmErr;
  final String? apiErr;

  final bool hideCurrent;
  final bool hideNew;
  final bool hideConfirm;
  final bool isSaving;

  const ChangePasswordState({
    required this.current,
    required this.newPass,
    required this.confirm,
    required this.currentErr,
    required this.newErr,
    required this.confirmErr,
    required this.apiErr,
    required this.hideCurrent,
    required this.hideNew,
    required this.hideConfirm,
    required this.isSaving,
  });

  ChangePasswordState copyWith({
    String? current,
    String? newPass,
    String? confirm,
    String? currentErr,
    String? newErr,
    String? confirmErr,
    String? apiErr,
    bool? hideCurrent,
    bool? hideNew,
    bool? hideConfirm,
    bool? isSaving,
  }) {
    return ChangePasswordState(
      current: current ?? this.current,
      newPass: newPass ?? this.newPass,
      confirm: confirm ?? this.confirm,
      currentErr: currentErr,
      newErr: newErr,
      confirmErr: confirmErr,
      apiErr: apiErr,
      hideCurrent: hideCurrent ?? this.hideCurrent,
      hideNew: hideNew ?? this.hideNew,
      hideConfirm: hideConfirm ?? this.hideConfirm,
      isSaving: isSaving ?? this.isSaving,
    );
  }

  static const initial = ChangePasswordState(
    current: '',
    newPass: '',
    confirm: '',
    currentErr: null,
    newErr: null,
    confirmErr: null,
    apiErr: null,
    hideCurrent: true,
    hideNew: true,
    hideConfirm: true,
    isSaving: false,
  );
}

class ChangePasswordController extends StateNotifier<ChangePasswordState> {
  ChangePasswordController() : super(ChangePasswordState.initial);

  void setCurrent(String v) {
    state = state.copyWith(current: v, currentErr: null, apiErr: null);
  }

  void setNewPass(String v) {
    state = state.copyWith(newPass: v, newErr: null, apiErr: null);
  }

  void setConfirm(String v) {
    state = state.copyWith(confirm: v, confirmErr: null, apiErr: null);
  }

  void toggleHideCurrent() {
    state = state.copyWith(hideCurrent: !state.hideCurrent);
  }

  void toggleHideNew() {
    state = state.copyWith(hideNew: !state.hideNew);
  }

  void toggleHideConfirm() {
    state = state.copyWith(hideConfirm: !state.hideConfirm);
  }

  bool validate() {
    String? cErr;
    String? nErr;
    String? cfErr;

    final currentPass = state.current.trim();
    final newPass = state.newPass.trim();
    final confirmPass = state.confirm.trim();

    if (currentPass.isEmpty) {
      cErr = "Current password is required";
    } else if (currentPass.length < 6) {
      cErr = "Invalid current password";
    }

    if (newPass.isEmpty) {
      nErr = "New password is required";
    } else if (newPass.length < 6) {
      nErr = "Password must be at least 6 characters";
    } else if (currentPass == newPass) {
      nErr = "New password must be different";
    }

    if (confirmPass.isEmpty) {
      cfErr = "Confirm your password";
    } else if (newPass != confirmPass) {
      cfErr = "Passwords do not match";
    }

    state = state.copyWith(
      currentErr: cErr,
      newErr: nErr,
      confirmErr: cfErr,
      apiErr: null,
    );

    return cErr == null && nErr == null && cfErr == null;
  }

  Future<bool> submit() async {
    if (!validate()) return false;

    state = state.copyWith(isSaving: true, apiErr: null);

    try {
      await ApiCall.postJson(
        '/hotel/v1/staff/change-password',
        {
          'current_password': state.current.trim(),
          'new_password': state.newPass.trim(),
          'confirm_password': state.confirm.trim(),
        },
        requireAuth: true,
        includeHotelId: true,
      );

      state = ChangePasswordState.initial;
      return true;
    } on ApiException catch (e) {
      state = state.copyWith(
        isSaving: false,
        apiErr: e.message,
      );
      return false;
    } catch (e) {
      state = state.copyWith(
        isSaving: false,
        apiErr: 'Failed to change password. Please try again.',
      );
      return false;
    }
  }

  void reset() {
    state = ChangePasswordState.initial;
  }

  Future<void> refresh() async {
    state = state.copyWith(
      currentErr: null,
      newErr: null,
      confirmErr: null,
      apiErr: null,
      isSaving: false,
    );
  }
}

final changePasswordProvider =
    StateNotifierProvider<ChangePasswordController, ChangePasswordState>(
  (ref) => ChangePasswordController(),
);