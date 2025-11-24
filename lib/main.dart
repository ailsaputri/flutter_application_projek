import 'package:flutter/material.dart';
import 'package:flutter_application_projek/screen/login.dart';
import 'package:flutter_application_projek/screen/home_screen.dart';
import 'package:flutter_application_projek/services/notification_service.dart';
import 'package:flutter_application_projek/services/session_manager.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await NotificationService.initialize();
  
  final sessionManager = SessionManager.instance;
  final isLoggedIn = await sessionManager.isLoggedIn();
  final userId = await sessionManager.getUserId();
  
  runApp(MyApp(
    isLoggedIn: isLoggedIn,
    userId: userId,
  ));
}

class MyApp extends StatelessWidget {
  final bool isLoggedIn;
  final int? userId;
  
  const MyApp({
    super.key,
    required this.isLoggedIn,
    required this.userId,
  });

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      home: isLoggedIn && userId != null
          ? HomeScreen(userId: userId!)
          : const LoginPage(),
    );
  }
}
