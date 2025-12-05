import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'package:timezone/timezone.dart' as tz;

import 'screens/categories_screen.dart';
import 'screens/favourites_screens.dart';
import 'screens/meal_detail_screen.dart';
import 'models/meal_summary_model.dart';
import 'models/meal_detail_model.dart';
import 'services/api_service.dart';
import 'firebase_options.dart';


final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin =
FlutterLocalNotificationsPlugin();

final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

@pragma('vm:entry-point')
Future<void> _firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint(
      '📩 Background message: ${message.notification?.title} - ${message.notification?.body}');
}

/// Try to configure timezone using system name; fallback to UTC if fails.
Future<void> _configureLocalTimeZone() async {
  tz.initializeTimeZones();
  try {
    final String tzName = DateTime.now().timeZoneName;
    tz.setLocalLocation(tz.getLocation(tzName));
    debugPrint('Timezone set to: $tzName');
  } catch (e) {
    tz.setLocalLocation(tz.getLocation('UTC'));
    debugPrint('Could not set timezone from system name, fallback to UTC: $e');
  }
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  const AndroidInitializationSettings androidInitSettings =
  AndroidInitializationSettings('@mipmap/ic_launcher');

  final InitializationSettings initSettings =
  InitializationSettings(android: androidInitSettings);

  await flutterLocalNotificationsPlugin.initialize(
    initSettings,
    onDidReceiveNotificationResponse: (NotificationResponse response) async {
      final payload = response.payload;
      if (payload != null && payload.isNotEmpty) {
        try {
          final Map<String, dynamic> data = jsonDecode(payload);
          final mealId = data['id'] as String?;
          if (mealId != null && mealId.isNotEmpty) {
            navigatorKey.currentState?.push(
              MaterialPageRoute(
                builder: (_) => MealDetailScreenWrapper(mealId: mealId),
              ),
            );
          }
        } catch (e) {
          debugPrint('Error parsing notification payload: $e');
        }
      }
    },
  );

  FirebaseMessaging.onBackgroundMessage(_firebaseMessagingBackgroundHandler);

  runApp(const MealRecipesApp());
}

/// Wrapper to navigate to MealDetailScreen using your constructor
class MealDetailScreenWrapper extends StatelessWidget {
  final String mealId;
  const MealDetailScreenWrapper({super.key, required this.mealId});

  @override
  Widget build(BuildContext context) {
    try {
      return MealDetailScreen(mealId: mealId);
    } catch (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        Navigator.of(context).pushNamed('/meal_detail', arguments: mealId);
      });
      return const Scaffold(body: SizedBox.shrink());
    }
  }
}

class MealRecipesApp extends StatefulWidget {
  const MealRecipesApp({super.key});

  @override
  State<MealRecipesApp> createState() => _MealRecipesAppState();
}

class _MealRecipesAppState extends State<MealRecipesApp> {
  final List<MealSummary> _favouriteMeals = [];
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _initFCM();
      _scheduleDailyRandomRecipeAt0025();
    });
  }

  Future<void> _initFCM() async {
    final messaging = FirebaseMessaging.instance;
    await messaging.requestPermission(alert: true, badge: true, sound: true);

    final token = await messaging.getToken();
    debugPrint('🔔 FCM TOKEN: $token');

    FirebaseMessaging.onMessage.listen((RemoteMessage message) {
      final notification = message.notification;
      if (notification != null && mounted) {
        final ctx = navigatorKey.currentContext;
        if (ctx != null) {
          ScaffoldMessenger.of(ctx).showSnackBar(
            SnackBar(content: Text(notification.title ?? 'Recipe of the Day')),
          );
        }
      }
    });

    FirebaseMessaging.onMessageOpenedApp.listen((RemoteMessage message) {
      final notification = message.notification;
      debugPrint(
          '📨 ON MESSAGE OPENED APP: ${notification?.title} - ${notification?.body}');
    });

    final initialMessage = await messaging.getInitialMessage();
    if (initialMessage != null) {
      final notification = initialMessage.notification;
      debugPrint(
          '🚀 APP OPENED FROM TERMINATED BY NOTIFICATION: ${notification?.title} - ${notification?.body}');
    }

    final details =
    await flutterLocalNotificationsPlugin.getNotificationAppLaunchDetails();
    if (details != null && details.didNotificationLaunchApp) {
      final payload = details.notificationResponse?.payload;
      if (payload != null && payload.isNotEmpty) {
        try {
          final Map<String, dynamic> data = jsonDecode(payload);
          final mealId = data['id'] as String?;
          if (mealId != null && mealId.isNotEmpty) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              navigatorKey.currentState?.push(
                MaterialPageRoute(
                  builder: (_) => MealDetailScreenWrapper(mealId: mealId),
                ),
              );
            });
          }
        } catch (e) {
          debugPrint('Error parsing launch payload: $e');
        }
      }
    }
  }

  /// Cancel existing (id=0) and schedule a new daily notification for 00:25 local time.
  Future<void> _scheduleDailyRandomRecipeAt0025() async {
    // configure timezone (non-blocking)
    _configureLocalTimeZone();

    try {
      await flutterLocalNotificationsPlugin.cancel(0);
    } catch (e) {
      debugPrint('Warning: could not cancel previous notification: $e');
    }

    String title = 'Recipe of the Day';
    String body = 'Check out a random recipe!';
    String payload = jsonEncode({'id': '', 'name': body});

    try {
      final MealDetail r =
      await _apiService.getRandomMeal().timeout(const Duration(seconds: 15));
      title = 'Recipe of the Day: ${r.strMeal}';
      body = r.strMeal;
      payload = jsonEncode({'id': r.idMeal, 'name': r.strMeal});
    } on TimeoutException catch (e) {
      debugPrint('⏱️ getRandomMeal timed out: $e — using fallback text');
    } on SocketException catch (e) {
      debugPrint('🌐 Network error fetching random meal: $e — using fallback text');
    } catch (e) {
      debugPrint('❌ Unexpected error fetching random meal: $e — using fallback text');
    }

    final nowLocal = DateTime.now();
    DateTime scheduledLocal =
    DateTime(nowLocal.year, nowLocal.month, nowLocal.day, 12, 39);
    if (scheduledLocal.isBefore(nowLocal)) {
      scheduledLocal = scheduledLocal.add(const Duration(days: 1));
    }
    final tz.TZDateTime scheduledTz = tz.TZDateTime.from(scheduledLocal, tz.local);

    const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
      'daily_recipe_channel',
      'Daily Recipes',
      channelDescription: 'Daily recipe reminders',
      importance: Importance.max,
      priority: Priority.high,
      playSound: true,
    );

    const NotificationDetails platformDetails =
    NotificationDetails(android: androidDetails);

    await flutterLocalNotificationsPlugin.show(
      0,
      'Recipe of the Day',
      'Check out a random recipe! 🍽️',
      NotificationDetails(
        android: AndroidNotificationDetails(
          'instant_channel',
          'Instant Notifications',
          importance: Importance.max,
          priority: Priority.high,
        ),
      ),
    );


    debugPrint('✅ Scheduled daily notification at $scheduledTz with payload: $payload');
  }

  // Add/remove favourite
  void _toggleFavourite(MealSummary meal) {
    final exists = _favouriteMeals.any((m) => m.idMeal == meal.idMeal);
    setState(() {
      if (exists) {
        _favouriteMeals.removeWhere((m) => m.idMeal == meal.idMeal);
      } else {
        _favouriteMeals.add(meal);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      navigatorKey: navigatorKey,
      title: 'Meal Recipes',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
        useMaterial3: true,
      ),
      home: CategoriesScreen(
        favouriteMeals: _favouriteMeals,
        onToggleFavourite: _toggleFavourite,
      ),
      routes: {
        FavouritesScreen.routeName: (_) => FavouritesScreen(
          favouriteMeals: _favouriteMeals,
          onToggleFavourite: _toggleFavourite,
        ),
      },
    );
  }
}
