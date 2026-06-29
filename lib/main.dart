import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';

import 'package:login_page/core/api/api_call.dart';
import 'package:login_page/core/auth/auth_provider.dart';
import 'package:login_page/core/notifications/notification_service.dart';
import 'package:login_page/core/socket/socket_provider.dart';
import 'package:login_page/slug.dart';

import 'firebase_options.dart';

final navigatorKey = GlobalKey<NavigatorState>();

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  if (!kIsWeb) {
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  final notificationService = NotificationService();
  await notificationService.init();

  final token = await notificationService.getDeviceToken();
  debugPrint("FCM TOKEN: $token");

  final container = ProviderContainer();
  ApiCall.attachContainer(container);

  await ApiCall.init();
  await container.read(authProvider.notifier).restoreSession();

  // Initialize socket provider
  container.read(socketProvider.notifier);

  runApp(
    UncontrolledProviderScope(
      container: container,
      child: const MyApp(),
    ),
  );
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      debugShowCheckedModeBanner: false,
      title: 'Hotel Management',
      theme: ThemeData(
        useMaterial3: true,
        colorSchemeSeed: Colors.blue,
      ),
      home: const HotelSlugScreen(),
    );
  }
}