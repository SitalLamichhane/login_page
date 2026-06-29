import 'dart:io'; // for Platform (mobile only)
import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart' show kIsWeb; // ✅ SAFE platform check
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:login_page/core/setting/change_password_provider.dart';

class Setting extends ConsumerWidget {
  const Setting({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // 🎨 Same colors as login
    const bg = Color(0xFFF6F6F6);
    const card = Color(0xFFFDF9F1);
    const border = Color(0xFFE7DCC7);
    const textDark = Color(0xFF2E2A1F);
    const muted = Color(0xFF7A6F5A);
    const accent = Color(0xFFE07A22);

    const fbBlue = Color(0xFF1877F2); // refresh blue (Facebook-like)

    final st = ref.watch(changePasswordProvider);
    final ctrl = ref.read(changePasswordProvider.notifier);

    // ✅ refresh handler (same logic)
    Future<void> onRefresh() async {
      await ref.read(changePasswordProvider.notifier).refresh();
    }

    // ✅ Your original UI content (SAME), but FIX: remove nested scroll from inside.
    // We keep padding=16 exactly like before.
    final content = LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final cardWidth = w < 420 ? w * 0.92 : w < 900 ? 420.0 : 520.0;

        return Center(
          child: Padding(
            padding: const EdgeInsets.all(16), // ✅ same as before
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: cardWidth),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: card,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: border),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.06),
                      blurRadius: 16,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 🔹 Header
                    Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: accent.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(
                            Icons.lock_reset_rounded,
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Change Password",
                                style: TextStyle(
                                  color: textDark,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              SizedBox(height: 2),
                              Text(
                                "Update your password to continue",
                                style: TextStyle(
                                  color: muted,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(context),
                          child: const Text("Back"),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // 🔐 CURRENT PASSWORD
                    const Text(
                      "Current Password",
                      style: TextStyle(
                        color: textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _PasswordField(
                      value: st.current,
                      errorText: st.currentErr,
                      hide: st.hideCurrent,
                      onToggleHide: ctrl.toggleHideCurrent,
                      onChanged: ctrl.setCurrent,
                    ),

                    const SizedBox(height: 12),

                    // 🔐 NEW PASSWORD
                    const Text(
                      "New Password",
                      style: TextStyle(
                        color: textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _PasswordField(
                      value: st.newPass,
                      errorText: st.newErr,
                      hide: st.hideNew,
                      onToggleHide: ctrl.toggleHideNew,
                      onChanged: ctrl.setNewPass,
                    ),

                    const SizedBox(height: 12),

                    // 🔐 CONFIRM PASSWORD
                    const Text(
                      "Confirm Password",
                      style: TextStyle(
                        color: textDark,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    _PasswordField(
                      value: st.confirm,
                      errorText: st.confirmErr,
                      hide: st.hideConfirm,
                      onToggleHide: ctrl.toggleHideConfirm,
                      onChanged: ctrl.setConfirm,
                    ),

                    const SizedBox(height: 16),

                    SizedBox(
                      height: 44,
                      child: ElevatedButton.icon(
                        onPressed: st.isSaving
                            ? null
                            : () async {
                                final ok = await ref
                                    .read(changePasswordProvider.notifier)
                                    .submit();
                                if (!context.mounted) return;

                                if (ok) {
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text("Password changed successfully ✅"),
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                  Navigator.pop(context);
                                }
                              },
                        icon: st.isSaving
                            ? const SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: Colors.white,
                                ),
                              )
                            : const Icon(Icons.check_circle_rounded, size: 18),
                        label: Text(
                          st.isSaving ? "Saving..." : "Save Password",
                          style: const TextStyle(
                            fontWeight: FontWeight.w800,
                            fontSize: 13,
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: accent,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );

    // ✅ ANDROID: only ONE scrollable (fix)
    final androidBody = RefreshIndicator(
      color: fbBlue,
      onRefresh: onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: content,
      ),
    );

    // ✅ iOS: CustomScrollView owns scrolling (fix)
    final iosBody = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverRefreshControl(
          onRefresh: onRefresh,
          builder: (context, refreshState, pulledExtent, refreshTriggerPullDistance,
              refreshIndicatorExtent) {
            final progress =
                (pulledExtent / refreshTriggerPullDistance).clamp(0.0, 1.0);
            final show =
                pulledExtent > 8 || refreshState == RefreshIndicatorMode.refresh;

            return SizedBox(
              height: pulledExtent,
              child: Center(
                child: AnimatedOpacity(
                  duration: const Duration(milliseconds: 120),
                  opacity: show ? progress : 0,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(999),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.10),
                          blurRadius: 10,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        SizedBox(
                          width: 16,
                          height: 16,
                          child: CupertinoTheme(
                            data: const CupertinoThemeData(primaryColor: fbBlue),
                            child: refreshState == RefreshIndicatorMode.refresh
                                ? const CupertinoActivityIndicator(radius: 9)
                                : CupertinoActivityIndicator.partiallyRevealed(
                                    radius: 9,
                                    progress: progress,
                                  ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          refreshState == RefreshIndicatorMode.refresh
                              ? "Refreshing..."
                              : "Pull to refresh",
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            color: Colors.black87,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          },
        ),

        // ✅ IMPORTANT: Use SliverToBoxAdapter for content (no nested scroll)
        SliverToBoxAdapter(child: content),
      ],
    );

    // ✅ SAFE platform check (prevents web/desktop crash)
    final bool isIOS = !kIsWeb && Platform.isIOS;

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: isIOS ? iosBody : androidBody,
      ),
    );
  }
}

class _PasswordField extends StatelessWidget {
  final String value;
  final String? errorText;
  final ValueChanged<String> onChanged;

  final bool hide;
  final VoidCallback onToggleHide;

  const _PasswordField({
    required this.value,
    required this.errorText,
    required this.onChanged,
    required this.hide,
    required this.onToggleHide,
  });

  @override
  Widget build(BuildContext context) {
    const border = Color(0xFFE7DCC7);
    const muted = Color(0xFF7A6F5A);

    return TextFormField(
      initialValue: value,
      onChanged: onChanged,
      obscureText: hide,
      decoration: InputDecoration(
        hintText: "••••••••",
        errorText: errorText,
        prefixIcon: const Icon(Icons.lock_rounded, color: muted, size: 18),
        suffixIcon: IconButton(
          onPressed: onToggleHide,
          icon: Icon(
            hide ? Icons.visibility_rounded : Icons.visibility_off_rounded,
            color: muted,
          ),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(color: border, width: 1.3),
        ),
      ),
    );
  }
}
