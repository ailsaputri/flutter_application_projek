import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

class NotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  
  static bool _isInitialized = false;

  static Future<void> initialize() async {
    final prefs = await SharedPreferences.getInstance();
    final hasAskedBefore = prefs.getBool('notification_permission_asked') ?? false;

    
    final currentStatus = await Permission.notification.status;
    
    
    if (!hasAskedBefore) {
      final status = await Permission.notification.request();
      await prefs.setBool('notification_permission_asked', true);
      
      if (!status.isGranted) {
        print('Izin notifikasi ditolak');
       
      }
    } else {
      
      if (!currentStatus.isGranted) {
        print('Izin notifikasi tidak diberikan');
       
      }
    }

    
    final androidInit = const AndroidInitializationSettings('@mipmap/ic_launcher');
    final iosInit = const DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );
    final initSettings = InitializationSettings(android: androidInit, iOS: iosInit);

    await _plugin.initialize(initSettings);

    
    const channel = AndroidNotificationChannel(
      'payment_channel',
      'Pembayaran',
      description: 'Notifikasi untuk status pembayaran',
      importance: Importance.high,
    );

    final android = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    await android?.createNotificationChannel(channel);
    
    _isInitialized = true;
  }

  static Future<void> showPaymentSuccess({
    String title = 'Pembayaran Berhasil',
    String body = 'Struk Anda telah dibuat.',
    bool onlyWhenBackground = true,
  }) async {
    
    if (!_isInitialized) {
      print('NotificationService belum diinisialisasi');
      return;
    }
    
    
    if (onlyWhenBackground) {
      final state = WidgetsBinding.instance.lifecycleState;
      if (state == AppLifecycleState.resumed) {
        
        return;
      }
    }

    
    final status = await Permission.notification.status;
    if (!status.isGranted) {
      print('Izin notifikasi tidak diberikan, skip notifikasi');
      return;
    }
    
    final bodyShort = body.length > 70 ? body.substring(0, 70) + '…' : body;

    final androidDetails = AndroidNotificationDetails(
      'payment_channel',
      'Pembayaran',
      channelDescription: 'Notifikasi untuk status pembayaran',
      importance: Importance.high,
      priority: Priority.high,
      icon: '@mipmap/ic_launcher',
      color: const Color(0xFFA35C7A), 
      colorized: true,
      enableVibration: true,
      playSound: true,
      ticker: 'FlixGo',
      styleInformation: null,
      subText: 'FlixGo',
      category: AndroidNotificationCategory.status,
      onlyAlertOnce: true,
      autoCancel: true,
      timeoutAfter: 3000,
    );
    const iosDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: true,
    );
    final details = NotificationDetails(android: androidDetails, iOS: iosDetails);

    await _plugin.show(1110, title, bodyShort, details);
  }
}
