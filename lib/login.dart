import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/widgets/app_back_wrapper.dart';
import 'package:login_page/kitchen.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:login_page/core/slug/slug_provider.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/dashboard.dart';
import 'package:login_page/slug.dart';

class HotelLoginPage extends ConsumerStatefulWidget {
  const HotelLoginPage({super.key});

  @override
  ConsumerState<HotelLoginPage> createState() => _HotelLoginPageState();
}

class _HotelLoginPageState extends ConsumerState<HotelLoginPage> {
  final TextEditingController emailCtrl = TextEditingController();
  final TextEditingController passCtrl = TextEditingController();

  bool rememberMe = false;
  String? emailError;
  String? passError;

  ProviderSubscription<AuthState>? _authSub;
  OverlayEntry? _errorOverlay;

  static const String _kRememberMe = 'remember_me';
  static const String _kSavedEmail = 'saved_email';

  @override
  void initState() {
    super.initState();
    _loadRemember();

    _authSub = ref.listenManual<AuthState>(
      authProvider,
      (previous, next) {
        if (!mounted) return;

        if (next.isAuthenticated && previous?.isAuthenticated != true) {
          switch (next.staffRole) {
            case StaffRole.waiter:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Cafeapp()),
              );
              break;

            case StaffRole.kitchen:
              final hotelInfo = ref.read(hotelInfoProvider);

              Navigator.pushReplacement(
                context,
                MaterialPageRoute(
                  builder: (_) => KitchenViewPage(
                    hotelSlug: hotelInfo?.slug ?? '',
                    userName: next.staffName ?? 'Kitchen Staff',
                  ),
                ),
              );
              break;

            case StaffRole.unknown:
              Navigator.pushReplacement(
                context,
                MaterialPageRoute(builder: (_) => const Cafeapp()),
              );
              break;
          }
          return;
        }

        final error = next.errorMessage?.trim();

        if (error != null &&
            error.isNotEmpty &&
            error != previous?.errorMessage &&
            error.toLowerCase() != 'authentication required') {
          _showLoginError(error);
        }
      },
    );
  }

  void _showLoginError(String message) {
    _errorOverlay?.remove();
    _errorOverlay = null;

    final overlay = Overlay.of(context);

    _errorOverlay = OverlayEntry(
      builder: (context) {
        return Positioned(
          top: MediaQuery.of(context).padding.top + 14,
          left: 16,
          right: 16,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              duration: const Duration(milliseconds: 250),
              tween: Tween(begin: -40, end: 0),
              curve: Curves.easeOut,
              builder: (context, value, child) {
                return Transform.translate(
                  offset: Offset(0, value),
                  child: Opacity(
                    opacity: 1 - (value.abs() / 40),
                    child: child,
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 13,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF242526),
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: const [
                    BoxShadow(
                      color: Colors.black26,
                      blurRadius: 16,
                      offset: Offset(0, 6),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    const CircleAvatar(
                      radius: 15,
                      backgroundColor: Color(0xFFE53935),
                      child: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        message,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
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

    overlay.insert(_errorOverlay!);

    Future.delayed(const Duration(seconds: 3), () {
      if (!mounted) return;
      _errorOverlay?.remove();
      _errorOverlay = null;
    });
  }

  Future<void> _loadRemember() async {
    final prefs = await SharedPreferences.getInstance();
    final rm = prefs.getBool(_kRememberMe) ?? false;
    final savedEmail = prefs.getString(_kSavedEmail) ?? '';

    if (!mounted) return;

    setState(() {
      rememberMe = rm;
      if (rm && savedEmail.isNotEmpty) {
        emailCtrl.text = savedEmail;
      }
    });
  }

  Future<void> _persistRemember() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRememberMe, rememberMe);

    if (rememberMe) {
      await prefs.setString(
        _kSavedEmail,
        emailCtrl.text.trim().toLowerCase(),
      );
    } else {
      await prefs.remove(_kSavedEmail);
    }
  }

  bool _isValidEmail(String email) {
    return RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(email.trim());
  }

  bool _validate() {
    String? eErr;
    String? pErr;

    if (emailCtrl.text.trim().isEmpty) {
      eErr = 'Email is required';
    } else if (!_isValidEmail(emailCtrl.text)) {
      eErr = 'Enter a valid email';
    }

    if (passCtrl.text.isEmpty) {
      pErr = 'Password is required';
    } else if (passCtrl.text.length < 6) {
      pErr = 'Password must be at least 6 characters';
    }

    setState(() {
      emailError = eErr;
      passError = pErr;
    });

    return eErr == null && pErr == null;
  }

  Future<void> _onSignIn() async {
    FocusScope.of(context).unfocus();

    if (!_validate()) return;

    await _persistRemember();

    final hotelInfo = ref.read(hotelInfoProvider);

    if (hotelInfo == null) {
      if (!mounted) return;
      _showLoginError('Hotel not selected');
      return;
    }

    final String hotelId = hotelInfo.slug.toString().trim();

    if (hotelId.isEmpty) {
      _showLoginError('Hotel ID not found');
      return;
    }

    debugPrint("===== LOGIN DEBUG =====");
    debugPrint("hotel id: ${hotelInfo.slug}");
    debugPrint("hotel slug: ${hotelInfo.slug}");
    debugPrint("hotel name: ${hotelInfo.name}");
    debugPrint("email: ${emailCtrl.text.trim().toLowerCase()}");
    debugPrint("=======================");

    await ref.read(authProvider.notifier).login(
          email: emailCtrl.text.trim().toLowerCase(),
          password: passCtrl.text.trim(),
          hotelId: hotelId,
          rememberMe: rememberMe,
        );
  }

  @override
  void dispose() {
    _errorOverlay?.remove();
    _authSub?.close();
    emailCtrl.dispose();
    passCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final hotelInfo = ref.watch(hotelInfoProvider);

    final String slug =
        (hotelInfo?.slug.toString() ?? ref.watch(hotelSlugProvider).toString());

    final String cleanSlug = slug.trim();

    final String hotelName =
        (hotelInfo?.name.toString().trim().isNotEmpty == true)
            ? hotelInfo!.name.toString().trim()
            : 'Hotel';

    const Color bg = Color(0xFFF6F6F6);
    const Color card = Color(0xFFFDF9F1);
    const Color border = Color(0xFFE7DCC7);
    const Color textDark = Color(0xFF2E2A1F);
    const Color accent = Color(0xFFE07A22);

    return AppBackWrapper(
      backPage: const HotelSlugScreen(),
      child: Scaffold(
        backgroundColor: bg,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: card,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const Row(
                            children: [
                              Icon(
                                Icons.apartment_rounded,
                                color: accent,
                              ),
                              SizedBox(width: 8),
                              Text(
                                'Cafe Login',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: textDark,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: border),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            const TextSpan(
                                              text: 'Cafe Name: ',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF7A6F5A),
                                              ),
                                            ),
                                            TextSpan(
                                              text: hotelName,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF2E2A1F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            const TextSpan(
                                              text: 'URL Slug: ',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF7A6F5A),
                                              ),
                                            ),
                                            TextSpan(
                                              text: cleanSlug.isEmpty
                                                  ? '—'
                                                  : cleanSlug,
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF2E2A1F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Expanded(
                                      child: RichText(
                                        text: TextSpan(
                                          children: [
                                            const TextSpan(
                                              text: 'Status: ',
                                              style: TextStyle(
                                                fontSize: 12,
                                                fontWeight: FontWeight.w700,
                                                color: Color(0xFF7A6F5A),
                                              ),
                                            ),
                                            TextSpan(
                                              text: hotelInfo
                                                          ?.status.isNotEmpty ==
                                                      true
                                                  ? hotelInfo!.status
                                                  : '—',
                                              style: const TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w800,
                                                color: Color(0xFF2E2A1F),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 20),
                                  ],
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Email Address',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _InputField(
                            controller: emailCtrl,
                            hint: 'staff@hotel.com',
                            prefixIcon: Icons.mail,
                            errorText: emailError,
                            onChanged: (_) => setState(() => emailError = null),
                          ),
                          const SizedBox(height: 12),
                          const Text(
                            'Password',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 6),
                          _PasswordField(
                            controller: passCtrl,
                            errorText: passError,
                            onChanged: (_) => setState(() => passError = null),
                          ),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Checkbox(
                                value: rememberMe,
                                onChanged: auth.isLoading
                                    ? null
                                    : (v) => setState(() {
                                          rememberMe = v ?? false;
                                        }),
                                activeColor: accent,
                              ),
                              const Text('Remember me'),
                            ],
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 44,
                            child: ElevatedButton(
                              onPressed: auth.isLoading ? null : _onSignIn,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: accent,
                                foregroundColor: Colors.white,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: auth.isLoading
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : const Text(
                                      'Login',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String hint;
  final IconData prefixIcon;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _InputField({
    required this.controller,
    required this.hint,
    required this.prefixIcon,
    this.errorText,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: TextInputType.emailAddress,
      decoration: InputDecoration(
        hintText: hint,
        errorText: errorText,
        prefixIcon: Icon(prefixIcon),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}

class _PasswordField extends StatefulWidget {
  final TextEditingController controller;
  final String? errorText;
  final ValueChanged<String>? onChanged;

  const _PasswordField({
    required this.controller,
    this.errorText,
    this.onChanged,
  });

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool hide = true;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: widget.controller,
      onChanged: widget.onChanged,
      obscureText: hide,
      decoration: InputDecoration(
        hintText: '••••••••',
        errorText: widget.errorText,
        prefixIcon: const Icon(Icons.lock),
        suffixIcon: IconButton(
          onPressed: () => setState(() => hide = !hide),
          icon: Icon(hide ? Icons.visibility : Icons.visibility_off),
        ),
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
        ),
      ),
    );
  }
}