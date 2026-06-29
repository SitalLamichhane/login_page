// import 'package:flutter/material.dart';
// import 'package:flutter/services.dart';
// import 'package:flutter_riverpod/flutter_riverpod.dart';
// import 'package:login_page/core/forgot/forgot_password_provider.dart';

// class ForgotPasswordPage extends ConsumerStatefulWidget {
//   const ForgotPasswordPage({super.key});

//   @override
//   ConsumerState<ForgotPasswordPage> createState() =>
//       _ForgotPasswordPageState();
// }

// class _ForgotPasswordPageState extends ConsumerState<ForgotPasswordPage> {
//   final List<FocusNode> _focusNodes = List.generate(6, (_) => FocusNode());

//   @override
//   void dispose() {
//     for (final f in _focusNodes) {
//       f.dispose();
//     }
//     super.dispose();
//   }

//   void _showRightToast(
//     BuildContext context, {
//     required String message,
//     required Color bg,
//   }) {
//     final overlay = Overlay.of(context);
//     if (overlay == null) return;

//     late OverlayEntry entry;

//     entry = OverlayEntry(
//       builder: (_) => Positioned(
//         right: 16,
//         top: MediaQuery.of(context).padding.top + 16,
//         child: Material(
//           color: Colors.transparent,
//           child: Container(
//             padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
//             decoration: BoxDecoration(
//               color: bg,
//               borderRadius: BorderRadius.circular(12),
//               boxShadow: [
//                 BoxShadow(
//                   color: Colors.black.withValues(alpha: 0.15),
//                   blurRadius: 12,
//                   offset: const Offset(0, 8),
//                 ),
//               ],
//             ),
//             child: Text(
//               message,
//               style: const TextStyle(
//                 color: Colors.white,
//                 fontWeight: FontWeight.w800,
//                 fontSize: 12,
//               ),
//             ),
//           ),
//         ),
//       ),
//     );

//     overlay.insert(entry);
//     Future.delayed(const Duration(seconds: 2), () {
//       entry.remove();
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final state = ref.watch(forgotPasswordProvider);
//     final notifier = ref.read(forgotPasswordProvider.notifier);

//     const bg = Color(0xFFF6F6F6);
//     const card = Color(0xFFFDF9F1);
//     const border = Color(0xFFE7DCC7);
//     const muted = Color(0xFF7A6F5A);
//     const textDark = Color(0xFF2E2A1F);
//     const accent = Color(0xFFE07A22);

//     return Scaffold(
//       backgroundColor: bg,
//       body: SafeArea(
//         child: Center(
//           child: SingleChildScrollView(
//             padding: const EdgeInsets.all(16),
//             child: Container(
//               width: 420,
//               padding: const EdgeInsets.all(16),
//               decoration: BoxDecoration(
//                 color: card,
//                 borderRadius: BorderRadius.circular(14),
//                 border: Border.all(color: border),
//               ),
//               child: Column(
//                 crossAxisAlignment: CrossAxisAlignment.stretch,
//                 children: [
//                   Row(
//                     children: [
//                       const Text(
//                         "Forgot Password",
//                         style: TextStyle(
//                           fontSize: 18,
//                           fontWeight: FontWeight.w800,
//                           color: textDark,
//                         ),
//                       ),
//                       const Spacer(),
//                       if (state.codeSent)
//                         Text(
//                           state.timerText,
//                           style: TextStyle(
//                             fontWeight: FontWeight.w800,
//                             color: state.isExpired ? Colors.red : muted,
//                           ),
//                         ),
//                     ],
//                   ),
//                   const SizedBox(height: 14),

//                   const Text(
//                     "Email",
//                     style: TextStyle(fontWeight: FontWeight.w800),
//                   ),
//                   const SizedBox(height: 6),

//                   TextField(
//                     onChanged: notifier.setEmail,
//                     keyboardType: TextInputType.emailAddress,
//                     decoration: _inputDecoration("admin@hotel.com"),
//                   ),

//                   const SizedBox(height: 16),

//                   const Text(
//                     "6 Digit Code",
//                     style: TextStyle(fontWeight: FontWeight.w800),
//                   ),
//                   const SizedBox(height: 6),

//                   Row(
//                     mainAxisAlignment: MainAxisAlignment.spaceBetween,
//                     children: List.generate(6, (i) {
//                       return SizedBox(
//                         width: 44,
//                         child: TextField(
//                           focusNode: _focusNodes[i],
//                           enabled: state.codeSent && !state.isExpired,
//                           textAlign: TextAlign.center,
//                           maxLength: 1,
//                           keyboardType: TextInputType.number,
//                           inputFormatters: [
//                             FilteringTextInputFormatter.digitsOnly,
//                           ],
//                           decoration: _otpDecoration(),
//                           onChanged: (v) {
//                             notifier.setOtp(i, v);

//                             if (v.isNotEmpty && i < 5) {
//                               _focusNodes[i + 1].requestFocus();
//                             } else if (v.isEmpty && i > 0) {
//                               _focusNodes[i - 1].requestFocus();
//                             }
//                           },
//                           onTap: () {
//                             if (!state.codeSent || state.isExpired) return;
//                           },
//                         ),
//                       );
//                     }),
//                   ),

//                   if (state.error != null) ...[
//                     const SizedBox(height: 8),
//                     Text(
//                       state.error!,
//                       style: const TextStyle(color: Colors.red),
//                     ),
//                   ],

//                   if (state.message != null) ...[
//                     const SizedBox(height: 8),
//                     Text(
//                       state.message!,
//                       style: const TextStyle(color: Colors.green),
//                     ),
//                   ],

//                   const SizedBox(height: 16),

//                   SizedBox(
//                     height: 44,
//                     child: ElevatedButton(
//                       onPressed: state.isSending || state.isVerifying
//                           ? null
//                           : () async {
//                               if (!state.codeSent || state.canResend) {
//                                 await notifier.sendCode();

//                                 if (!mounted) return;

//                                 final newState =
//                                     ref.read(forgotPasswordProvider);

//                                 if (newState.error == null && newState.codeSent) {
//                                   _focusNodes[0].requestFocus();

//                                   _showRightToast(
//                                     context,
//                                     message: newState.message ?? "Code sent ✅",
//                                     bg: Colors.green,
//                                   );
//                                 } else if (newState.error != null) {
//                                   _showRightToast(
//                                     context,
//                                     message: newState.error!,
//                                     bg: Colors.red,
//                                   );
//                                 }
//                               } else {
//                                 final ok = await notifier.verifyCode();

//                                 if (!mounted) return;

//                                 final newState =
//                                     ref.read(forgotPasswordProvider);

//                                 _showRightToast(
//                                   context,
//                                   message: ok
//                                       ? (newState.message ?? "Successful ✅")
//                                       : (newState.error ?? "Invalid ❌"),
//                                   bg: ok ? Colors.green : Colors.red,
//                                 );

//                                 if (ok) {
//                                   Navigator.pushNamed(
//                                     context,
//                                     '/reset-password',
//                                     arguments: {
//                                       'email': newState.email,
//                                       'otp': newState.otp.join(),
//                                     },
//                                   );
//                                 }
//                               }
//                             },
//                       style: ElevatedButton.styleFrom(
//                         backgroundColor: accent,
//                         shape: RoundedRectangleBorder(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                       ),
//                       child: Text(
//                         state.isSending
//                             ? "Sending..."
//                             : state.isVerifying
//                                 ? "Verifying..."
//                                 : (!state.codeSent || state.canResend)
//                                     ? (state.canResend ? "Resend Code" : "Send Code")
//                                     : "Verify Code",
//                         style: const TextStyle(
//                           fontWeight: FontWeight.w800,
//                           color: Colors.white,
//                         ),
//                       ),
//                     ),
//                   ),

//                   const SizedBox(height: 10),

//                   TextButton(
//                     onPressed: () => Navigator.pop(context),
//                     child: const Text("Back to Login"),
//                   ),
//                 ],
//               ),
//             ),
//           ),
//         ),
//       ),
//     );
//   }

//   InputDecoration _inputDecoration(String hint) {
//     return InputDecoration(
//       hintText: hint,
//       filled: true,
//       fillColor: Colors.white,
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//     );
//   }

//   InputDecoration _otpDecoration() {
//     return InputDecoration(
//       counterText: "",
//       filled: true,
//       fillColor: Colors.white,
//       border: OutlineInputBorder(
//         borderRadius: BorderRadius.circular(12),
//       ),
//     );
//   }
// }