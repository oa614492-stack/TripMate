import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart' show FirebaseAuth;
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'firebase_options.dart';
import 'providers/auth_provider.dart';
import 'providers/theme_provider.dart';
import 'providers/trip_provider.dart';
import 'providers/weather_provider.dart';
import 'providers/places_provider.dart';
import 'screens/auth/login_screen.dart';
import 'screens/home/home_screen.dart';
import 'screens/groups/incoming_call_watcher.dart';
import 'services/app_config.dart';
import 'theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (AppConfig.useEmulators) {
    await Firebase.initializeApp(demoProjectId: 'demo-tripmate');
  } else {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  }
  if (!AppConfig.useEmulators &&
      !kIsWeb &&
      defaultTargetPlatform == TargetPlatform.android) {
    try {
      await FirebaseAppCheck.instance.activate(
        providerAndroid: kDebugMode
            ? const AndroidDebugProvider()
            : const AndroidPlayIntegrityProvider(),
      );
    } catch (_) {
      debugPrint("TripMate: App Check could not initialize.");
    }
  }
  FirebaseFirestore.instance.settings = const Settings(
    persistenceEnabled: true,
  );
  if (AppConfig.useEmulators) {
    await FirebaseAuth.instance.useAuthEmulator(AppConfig.host, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(AppConfig.host, 8080);
    await AppConfig.storage.useStorageEmulator(AppConfig.host, 9199);
    FirebaseFunctions.instanceFor(region: AppConfig.region)
        .useFunctionsEmulator(AppConfig.host, 5001);
  }
  final prefs = await SharedPreferences.getInstance();
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => ThemeProvider(prefs)),
        ChangeNotifierProvider(create: (_) => WeatherProvider()),
        ChangeNotifierProvider(create: (_) => PlacesProvider()),
        ChangeNotifierProxyProvider<AuthProvider, TripProvider>(
          create: (_) => TripProvider(),
          update: (_, auth, trips) {
            final provider = trips ?? TripProvider();
            final uid = auth.uid;
            Future.microtask(() => provider.listen(uid));
            return provider;
          },
        ),
      ],
      child: const TripMateApp(),
    ),
  );
}

class TripMateApp extends StatelessWidget {
  const TripMateApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'TripMate',
    debugShowCheckedModeBanner: false,
    theme: AppTheme.light,
    darkTheme: AppTheme.dark,
    themeMode: context.watch<ThemeProvider>().mode,
    locale: Locale(context.watch<ThemeProvider>().arabic ? 'ar' : 'en'),
    supportedLocales: const [Locale('en'), Locale('ar')],
    localizationsDelegates: GlobalMaterialLocalizations.delegates,
    builder: (context, child) => Directionality(
      textDirection: context.watch<ThemeProvider>().arabic
          ? TextDirection.rtl
          : TextDirection.ltr,
      child: child!,
    ),
    home: const AuthGate(),
  );
}

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});
  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    if (!auth.ready || (auth.busy && auth.user != null)) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return auth.user == null
        ? const LoginScreen()
        : IncomingCallWatcher(
            key: ValueKey(auth.uid),
            uid: auth.uid!,
            child: const HomeScreen(),
          );
  }
}
