import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'l10n/app_localizations.dart';
import 'screens/login_screen.dart';
//import 'screens/home_screen.dart';
import 'theme.dart';
import 'services/api_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await ApiService().init();

  // Removed isAuthenticated check as requested
  runApp(const JeevanRakshakApp());
}

class JeevanRakshakApp extends StatefulWidget {
  const JeevanRakshakApp({super.key});

  // 1. Static method to allow children to change the language
  static void setLocale(BuildContext context, Locale newLocale) {
    _JeevanRakshakAppState? state = context
        .findAncestorStateOfType<_JeevanRakshakAppState>();
    state?.setLocale(newLocale);
  }

  @override
  State<JeevanRakshakApp> createState() => _JeevanRakshakAppState();
}

class _JeevanRakshakAppState extends State<JeevanRakshakApp> {
  // 2. State to hold the current language (Default: English)
  Locale _locale = const Locale('en');

  // 3. Function to update state
  void setLocale(Locale locale) {
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      onGenerateTitle: (context) => AppLocalizations.of(context)!.appTitle,
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightTheme,

      // 4. Pass the dynamic locale here
      locale: _locale,

      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('en'), // English
        Locale('ml'), // Malayalam
        Locale('as'),
        Locale('bn'),
        Locale('hi')
      ],

      // Always start with LoginScreen as requested
      home: const LoginScreen(),
    );
  }
}
