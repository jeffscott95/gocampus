import 'package:flutter_local_notifications/flutter_local_notifications.dart';

// ============================================================
// NOTIFICATIONS LOCALES (POPUP SYSTÈME)
// ============================================================
//
// Affiche une notification dans la barre système du téléphone,
// SANS passer par Cloud Functions (donc gratuit, pas besoin du
// forfait Blaze). Limite connue : ne fonctionne que pendant que
// l'app tourne (ouverte ou récemment mise en arrière-plan) — pas
// de popup si l'app est complètement fermée depuis longtemps,
// contrairement à une vraie notification push serveur.

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();

  static bool _initialise = false;

  static const String _channelId = 'gocampus_notifications';
  static const String _channelName = 'Notifications GoCampus';
  static const String _channelDescription =
      'Notifications de réservations et de trajets GoCampus';

  // ============================================================
  // INITIALISATION (à appeler une fois, tôt dans l'app)
  // ============================================================

  static Future<void> initialiser() async {
    if (_initialise) {
      return;
    }

    const AndroidInitializationSettings androidSettings =
        AndroidInitializationSettings('@mipmap/ic_launcher');

    const InitializationSettings settings = InitializationSettings(
      android: androidSettings,
    );

    await _plugin.initialize(
  settings: settings,
);
    const AndroidNotificationChannel channel = AndroidNotificationChannel(
      _channelId,
      _channelName,
      description: _channelDescription,
      importance: Importance.high,
    );

    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();

    await androidPlugin?.createNotificationChannel(channel);

    // Android 13+ : demande explicite de la permission d'afficher
    // des notifications (obligatoire, sinon rien ne s'affiche).
    await androidPlugin?.requestNotificationsPermission();

    _initialise = true;
  }

  // ============================================================
  // AFFICHER UNE NOTIFICATION
  // ============================================================

  static Future<void> afficher({
    required String titre,
    required String message,
  }) async {
    if (!_initialise) {
      await initialiser();
    }

    const AndroidNotificationDetails androidDetails =
        AndroidNotificationDetails(
      _channelId,
      _channelName,
      channelDescription: _channelDescription,
      importance: Importance.high,
      priority: Priority.high,
    );

    const NotificationDetails details = NotificationDetails(
      android: androidDetails,
    );

    // Un id basé sur l'heure courante pour éviter d'écraser une
    // notification précédente encore affichée.
    final int id =
        DateTime.now().millisecondsSinceEpoch.remainder(1 << 31);

    await _plugin.show(
      id: id,
      title: titre,
      body: message,
      notificationDetails: details,
    );
  }
}