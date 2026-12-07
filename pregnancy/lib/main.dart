import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'core/navigation/scroll_to_top.dart';
import 'core/preferences/app_session_prefs.dart';
import 'core/services/auth_service.dart';
import 'core/services/reminder_notification_service.dart';
import 'core/theme/app_colors.dart';
import 'features/splash/splash_screen.dart';
import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
    ),
  );

  await AppSessionPrefs.instance.init();

  if (DefaultFirebaseOptions.isConfigured) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    await AuthService.instance.configure();
  }

  try {
    await ReminderNotificationService.instance.init();
  } catch (e) {
    debugPrint('ReminderNotificationService init: $e');
  }

  runApp(const SehatMaaApp());
}

class SehatMaaApp extends StatelessWidget {
  const SehatMaaApp({super.key});

  static final _scrollToTopObserver = ScrollToTopOnPopObserver();

  @override
  Widget build(BuildContext context) {
    // Keep a single MaterialApp instance — rebuilding it on prefs notify
    // remounts navigation and feels like screens "reload".
    return MaterialApp(
      title: 'Sehat Maa',
      debugShowCheckedModeBanner: false,
      navigatorObservers: [_scrollToTopObserver],
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(
          seedColor: AppColors.magenta,
          primary: AppColors.burgundyDeep,
          secondary: AppColors.magenta,
          surface: AppColors.softPink,
        ),
        scaffoldBackgroundColor: AppColors.softPink,
        fontFamily: 'serif',
        textTheme: const TextTheme(
          displayLarge: TextStyle(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
            color: AppColors.burgundy,
          ),
          headlineMedium: TextStyle(
            fontFamily: 'serif',
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
          bodyMedium: TextStyle(
            fontFamily: 'sans-serif',
            color: AppColors.textDark,
          ),
        ),
      ),
      home: const SplashScreen(),
    );
  }
}
