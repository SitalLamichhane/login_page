import 'package:flutter/material.dart';
import 'package:login_page/main.dart';

class AppBackWrapper extends StatelessWidget {
  final Widget child;
  final Widget backPage;

  const AppBackWrapper({
    super.key,
    required this.child,
    required this.backPage,
  });

  @override
  Widget build(BuildContext context) {
    return WillPopScope(
      onWillPop: () async {
        navigatorKey.currentState?.pushReplacement(
          MaterialPageRoute(
            builder: (_) => backPage,
          ),
        );

        return false;
      },
      child: child,
    );
  }
}