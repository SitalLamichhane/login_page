import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/slug/slug_provider.dart';
import 'package:login_page/kitchen.dart';
import 'package:login_page/login.dart';
import 'package:login_page/dashboard.dart';

class HotelSlugScreen extends ConsumerStatefulWidget {
  const HotelSlugScreen({super.key});

  @override
  ConsumerState<HotelSlugScreen> createState() => _HotelSlugScreenState();
}

class _HotelSlugScreenState extends ConsumerState<HotelSlugScreen> {
  final _slugCtrl = TextEditingController();

  bool _didNavigateFromAuth = false;
  bool _isPopupShowing = false;

  static const bg = Color(0xFFF2EAD3);
  static const textDark = Color(0xFF2B2B2B);
  static const textMid = Color(0xFF6B6B6B);
  static const border = Color(0xFFE5DDC7);

  static const btn1 = Color(0xFFF1D27A);
  static const btn2 = Color(0xFFE7C55B);

  Widget _homeByRole(AuthState auth) {
    switch (auth.staffRole) {
      case StaffRole.kitchen:
        return KitchenViewPage(
          hotelSlug: ref.read(hotelSlugProvider),
          userName: auth.staffName ?? 'Kitchen Staff',
        );

      case StaffRole.waiter:
      case StaffRole.unknown:
        return const Cafeapp();
    }
  }

  @override
  void initState() {
    super.initState();

    ref.listenManual<AuthState>(
      authProvider,
      (previous, next) {
        if (!mounted) return;

        if (next.status == AuthStatus.authenticated && !_didNavigateFromAuth) {
          _didNavigateFromAuth = true;
          Navigator.pushReplacement(
            context,
            MaterialPageRoute(
              builder: (_) => _homeByRole(next),
            ),
          );
          return;
        }

        if (next.status == AuthStatus.unauthenticated) {
          _didNavigateFromAuth = false;
        }
      },
    );

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final auth = ref.read(authProvider);
      if (auth.status == AuthStatus.authenticated && !_didNavigateFromAuth) {
        _didNavigateFromAuth = true;
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (_) => _homeByRole(auth),
          ),
        );
      }
    });
  }

  @override
  void dispose() {
    _slugCtrl.dispose();
    super.dispose();
  }

  bool _isValidSlug(String slug) {
    final value = slug.trim();
    if (value.isEmpty) return false;

    final reg = RegExp(r'^[a-zA-Z0-9-]+$');
    return reg.hasMatch(value);
  }

  Future<void> _showPopOn({
  required String message,
  bool success = false,
}) async {
  if (!mounted || _isPopupShowing) return;

  _isPopupShowing = true;

  await showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'top_popup',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, animation, secondaryAnimation) {
      Future.delayed(const Duration(seconds: 2), () {
        if (Navigator.of(context).canPop()) {
          Navigator.of(context).pop();
        }
      });

      return SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: Material(
            color: Colors.transparent,
            child: Container(
              margin: const EdgeInsets.only(top: 14, left: 16, right: 16),
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              decoration: BoxDecoration(
                color: success ? const Color(0xFF198754) : const Color.fromARGB(255, 24, 23, 23),
                borderRadius: BorderRadius.circular(14),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.25),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Row(
                children: [
                  CircleAvatar(
                    radius: 15,
                    backgroundColor: Colors.white,
                    child: Icon(
                      success ? Icons.check_rounded : Icons.close_rounded,
                      color: success ? const Color(0xFF198754) : Colors.red,
                      size: 18,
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
    transitionBuilder: (context, animation, secondaryAnimation, child) {
      final offsetAnimation = Tween<Offset>(
        begin: const Offset(0, -1),
        end: Offset.zero,
      ).animate(
        CurvedAnimation(
          parent: animation,
          curve: Curves.easeOut,
        ),
      );

      return SlideTransition(
        position: offsetAnimation,
        child: FadeTransition(
          opacity: animation,
          child: child,
        ),
      );
    },
  );

  _isPopupShowing = false;
}
  Future<void> _continue() async {
    FocusScope.of(context).unfocus();

    final slug = _slugCtrl.text.trim().toLowerCase();

    if (slug.isEmpty) {
      _showPopOn(message: "Cafe slug cannot be empty");
      return;
    }

    if (!_isValidSlug(slug)) {
      _showPopOn(message: "Please enter a valid cafe slug");
      return;
    }

    final result = await ref.read(slugCheckProvider.notifier).checkSlug(slug);

    if (!mounted) return;

    if (result.error != null) {
      _showPopOn(message: result.error!);
      return;
    }

    if (!result.exists) {
      _showPopOn(message: "Hotel not found");
      return;
    }

    final backendSlug = (result.hotel?["slug"] ?? slug).toString();

    ref.read(hotelSlugProvider.notifier).state = backendSlug;

    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
        builder: (_) => const HotelLoginPage(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final slugState = ref.watch(slugCheckProvider);
    final authState = ref.watch(authProvider);

    if (authState.status == AuthStatus.loading ||
        authState.status == AuthStatus.initial) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: bg,
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final maxW = constraints.maxWidth;
            final cardWidth = maxW < 520 ? (maxW - 32) : 420.0;

            return Center(
              child: SingleChildScrollView(
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: cardWidth),
                  child: _Card(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 10,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white54,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: border),
                          ),
                          child: const Text(
                            "Step 1 of 2",
                            style: TextStyle(
                              color: textMid,
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        const Text(
                          "Enter Your Cafe Slug",
                          style: TextStyle(
                            color: textDark,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            height: 1.2,
                          ),
                        ),
                        if (slugState.response != null &&
                            slugState.exists &&
                            slugState.hotel?["name"] != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            "Found: ${slugState.hotel?["name"]}",
                            style: const TextStyle(
                              color: textDark,
                              fontSize: 13,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        const Text(
                          "CAFE SLUG",
                          style: TextStyle(
                            color: textMid,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.9,
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          controller: _slugCtrl,
                          textInputAction: TextInputAction.done,
                          onSubmitted: (_) => _continue(),
                          decoration: InputDecoration(
                            hintText: "hotel-buddha",
                            filled: true,
                            fillColor: Colors.white.withOpacity(0.9),
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide:
                                  const BorderSide(color: border, width: 1),
                            ),
                            focusedBorder: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12),
                              borderSide: BorderSide(
                                color: btn2.withOpacity(0.95),
                                width: 1.4,
                              ),
                            ),
                          ),
                        ),
                        if (slugState.error != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            slugState.error!,
                            style: const TextStyle(
                              color: Colors.red,
                              fontWeight: FontWeight.w700,
                              fontSize: 12,
                            ),
                          ),
                        ],
                        const SizedBox(height: 14),
                        SizedBox(
                          width: double.infinity,
                          height: 44,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              gradient: const LinearGradient(
                                begin: Alignment.centerLeft,
                                end: Alignment.centerRight,
                                colors: [btn1, btn2],
                              ),
                            ),
                            child: ElevatedButton(
                              onPressed: slugState.isLoading ? null : _continue,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.transparent,
                                shadowColor: Colors.transparent,
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  if (slugState.isLoading) ...[
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Color(0xFF2E2A1F),
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                  ],
                                  Text(
                                    slugState.isLoading
                                        ? "Checking..."
                                        : "Continue",
                                    style: const TextStyle(
                                      color: Color(0xFF2E2A1F),
                                      fontSize: 14,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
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
        ),
      ),
    );
  }
}

class _Card extends StatelessWidget {
  final Widget child;
  const _Card({required this.child});

  static const cardBg = Color(0xFFF8F4E7);
  static const border = Color(0xFFE5DDC7);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: border, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 18,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: child,
    );
  }
}