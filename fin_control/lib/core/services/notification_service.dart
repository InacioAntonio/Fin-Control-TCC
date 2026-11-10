import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;

  Future<void> initialize() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings(
      '@mipmap/ic_launcher',
    );
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    await _plugin.initialize(
      const InitializationSettings(android: androidSettings, iOS: iosSettings),
    );

    _initialized = true;
  }

  Future<bool> requestAndroidPermission() async {
    final androidPlugin = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    if (androidPlugin == null) return true;
    return await androidPlugin.requestNotificationsPermission() ?? true;
  }

  Future<void> showAlertNotification(String goalName, int percent) async {
    const androidDetails = AndroidNotificationDetails(
      'meta_alerta',
      'Alertas de Meta',
      channelDescription:
          'Notificações quando a economia atinge o limite de alerta da meta',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      1,
      'Meta de economia: $goalName',
      'Você já economizou $percent% da meta "$goalName". Falta pouco!',
      details,
    );
  }

  Future<void> showGoalReachedNotification(String goalName) async {
    const androidDetails = AndroidNotificationDetails(
      'meta_atingida',
      'Meta Atingida',
      channelDescription:
          'Notificações quando a economia atinge o valor da meta',
      importance: Importance.high,
      priority: Priority.high,
    );
    const iosDetails = DarwinNotificationDetails();
    const details = NotificationDetails(
      android: androidDetails,
      iOS: iosDetails,
    );

    await _plugin.show(
      2,
      'Meta atingida: $goalName',
      'Sua economia atingiu o valor da meta "$goalName". Parabéns!',
      details,
    );
  }
}
