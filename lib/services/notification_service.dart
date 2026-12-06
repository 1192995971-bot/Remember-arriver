import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// 纯本地通知，不依赖任何推送服务器。
class NotificationService {
  NotificationService._();
  static final instance = NotificationService._();

  final FlutterLocalNotificationsPlugin _plugin = FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  static const String channelId = 'biewangna_parcel_status';
  static const String channelName = '物流状态提醒';

  Future<void> init() async {
    if (_initialized) return;
    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const darwinSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: false,
      requestSoundPermission: true,
    );
    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: darwinSettings),
      onDidReceiveNotificationResponse: (response) {
        debugPrint('notification tapped: ${response.payload}');
      },
    );

    const channel = AndroidNotificationChannel(
      channelId,
      channelName,
      description: '包裹派送与签收状态变化时提醒',
      importance: Importance.high,
    );
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.createNotificationChannel(channel);
    await _plugin
        .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();
    await _plugin
        .resolvePlatformSpecificImplementation<IOSFlutterLocalNotificationsPlugin>()
        ?.requestPermissions(alert: true, sound: true, badge: false);

    _initialized = true;
  }

  Future<void> showParcelUpdate({
    required String company,
    required String status,
    required String detail,
    String? payload,
  }) async {
    if (!_initialized) return;
    const androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      channelDescription: '包裹派送与签收状态变化时提醒',
      importance: Importance.high,
      priority: Priority.high,
      ticker: '物流状态更新',
      styleInformation: BigTextStyleInformation(''),
    );
    const darwinDetails = DarwinNotificationDetails(
      presentAlert: true,
      presentBadge: false,
      presentSound: true,
    );
    await _plugin.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      '$company · $status',
      detail,
      const NotificationDetails(android: androidDetails, iOS: darwinDetails),
      payload: payload,
    );
  }
}
