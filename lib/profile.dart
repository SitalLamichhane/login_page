import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/profile/profile_provider.dart';
import 'package:login_page/core/staff/staff_provider.dart';
import 'package:login_page/core/utils/platform_io.dart' as pio;

class ProfileApp extends StatelessWidget {
  const ProfileApp({super.key});

  @override
  Widget build(BuildContext context) => const ProfilePage();
}

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  double _s(BuildContext context) {
    final w = MediaQuery.of(context).size.width;
    return (w / 390.0).clamp(0.85, 1.30);
  }

  String? _fullImageUrl(String? image) {
    if (image == null || image.trim().isEmpty) return null;

    final cleanImage = image.trim();

    if (cleanImage.startsWith('http://') ||
        cleanImage.startsWith('https://')) {
      return cleanImage;
    }

    final base = ApiCall.baseUrl.replaceFirst('/api', '');

    if (cleanImage.startsWith('/')) return '$base$cleanImage';
    return '$base/$cleanImage';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    const bg = Color(0xFFF6F6F6);
    const card = Color(0xFFFDF9F1);
    const border = Color(0xFFE7DCC7);
    const textDark = Color(0xFF2E2A1F);
    const muted = Color(0xFF7A6F5A);
    const accent = Color(0xFFE07A22);
    const fbBlue = Color(0xFF1877F2);

    final st = ref.watch(profileProvider);
    final p = st.profile;
    final s = _s(context);

    Future<void> _onRefresh() async {
      await ref.read(profileProvider.notifier).load();
      await ref.read(staffProfileProvider.notifier).load();
      await ref.read(staffAvatarProvider.notifier).load();
    }

    final pad = 16 * s;
    final cardRadius = 14 * s;
    final avatarRadius = (52 * s).clamp(42.0, 78.0);
    final avatarUrl = _fullImageUrl(p.profileImage);

    debugPrint("PROFILE IMAGE RAW: ${p.profileImage}");
    debugPrint("PROFILE IMAGE URL: $avatarUrl");

    if (st.isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (st.error != null)
          Container(
            margin: EdgeInsets.only(bottom: 12 * s),
            padding: EdgeInsets.all(12 * s),
            decoration: BoxDecoration(
              color: Colors.red.shade50,
              borderRadius: BorderRadius.circular(12 * s),
              border: Border.all(color: Colors.red.shade200),
            ),
            child: Text(
              "Could not refresh profile from server.\n${st.error}",
              style: TextStyle(
                fontSize: 12.5 * s,
                fontWeight: FontWeight.w700,
                color: Colors.red.shade700,
              ),
            ),
          ),

        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16 * s),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: border),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 18 * s,
                offset: Offset(0, 10 * s),
              ),
            ],
          ),
          child: Column(
            children: [
              Container(
                padding: EdgeInsets.all(4 * s),
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  border: Border.all(color: border),
                ),
                child: ClipOval(
                  child: SizedBox(
                    width: avatarRadius * 2,
                    height: avatarRadius * 2,
                    child: avatarUrl != null
                        ? Image.network(
                            avatarUrl,
                            fit: BoxFit.cover,
                            errorBuilder: (context, error, stackTrace) {
                              debugPrint("PROFILE IMAGE LOAD ERROR: $error");

                              return Container(
                                color: Colors.grey.shade200,
                                child: Icon(
                                  Icons.person,
                                  size: avatarRadius,
                                  color: Colors.grey,
                                ),
                              );
                            },
                          )
                        : Container(
                            color: Colors.grey.shade200,
                            child: Icon(
                              Icons.person,
                              size: avatarRadius,
                              color: Colors.grey,
                            ),
                          ),
                  ),
                ),
              ),

              SizedBox(height: 12 * s),

              Text(
                p.name,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 22 * s,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),

              SizedBox(height: 6 * s),

              Text(
                "@${p.username}",
                style: TextStyle(
                  fontSize: 13.5 * s,
                  fontWeight: FontWeight.w600,
                  color: muted,
                ),
              ),

              if (p.hotelName.isNotEmpty) ...[
                SizedBox(height: 6 * s),
                Text(
                  p.hotelName,
                  style: TextStyle(
                    fontSize: 12.5 * s,
                    fontWeight: FontWeight.w700,
                    color: accent,
                  ),
                ),
              ],
            ],
          ),
        ),

        SizedBox(height: 12 * s),

        Container(
          width: double.infinity,
          padding: EdgeInsets.all(16 * s),
          decoration: BoxDecoration(
            color: card,
            borderRadius: BorderRadius.circular(cardRadius),
            border: Border.all(color: border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "About",
                style: TextStyle(
                  fontSize: 15.5 * s,
                  fontWeight: FontWeight.w900,
                  color: textDark,
                ),
              ),

              SizedBox(height: 12 * s),

             

              Divider(height: 18 * s, color: border),

              _AboutRow(
                s: s,
                icon: Icons.work_outline,
                label: "Role",
                value: p.role,
                labelSize: 12 * s,
                valueSize: 15 * s,
              ),

              Divider(height: 18 * s, color: border),

              _AboutRow(
                s: s,
                icon: Icons.person_outline,
                label: "Name",
                value: p.name,
                labelSize: 12 * s,
                valueSize: 15 * s,
              ),

              Divider(height: 18 * s, color: border),

              _AboutRow(
                s: s,
                icon: Icons.email_outlined,
                label: "Email",
                value: p.email.isEmpty ? "Not set" : p.email,
                labelSize: 12 * s,
                valueSize: 15 * s,
              ),

              Divider(height: 18 * s, color: border),

              _AboutRow(
                s: s,
                icon: Icons.phone_outlined,
                label: "Phone",
                value: p.phone.isEmpty ? "Not set" : p.phone,
                labelSize: 12 * s,
                valueSize: 15 * s,
              ),
            ],
          ),
        ),
      ],
    );

    final androidBody = RefreshIndicator(
      color: fbBlue,
      onRefresh: _onRefresh,
      child: SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(pad, 10 * s, pad, 24 * s),
        child: content,
      ),
    );

    final iosBody = CustomScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      slivers: [
        CupertinoSliverRefreshControl(onRefresh: _onRefresh),
        SliverPadding(
          padding: EdgeInsets.fromLTRB(pad, 10 * s, pad, 24 * s),
          sliver: SliverToBoxAdapter(child: content),
        ),
      ],
    );

    return Scaffold(
      backgroundColor: bg,
      appBar: AppBar(
        backgroundColor: bg,
        elevation: 0,
        centerTitle: true,
        title: Text(
          "Profile",
          style: TextStyle(
            fontSize: 18 * s,
            fontWeight: FontWeight.w800,
            color: textDark,
          ),
        ),
      ),
      body: SafeArea(
        child: pio.isIOS ? iosBody : androidBody,
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  final double s;
  final IconData icon;
  final String label;
  final String value;
  final double labelSize;
  final double valueSize;

  const _AboutRow({
    required this.s,
    required this.icon,
    required this.label,
    required this.value,
    required this.labelSize,
    required this.valueSize,
  });

  @override
  Widget build(BuildContext context) {
    const muted = Color(0xFF7A6F5A);
    const textDark = Color(0xFF2E2A1F);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: muted, size: 20 * s),
        SizedBox(width: 12 * s),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: labelSize,
                  color: muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              SizedBox(height: 3 * s),
              Text(
                value,
                style: TextStyle(
                  fontSize: valueSize,
                  color: textDark,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}