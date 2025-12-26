import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:provider/provider.dart';
import 'game/managers/level_manager.dart';
import 'game/managers/life_manager.dart';
import 'game/managers/item_manager.dart';
import 'services/persistence_service.dart';
import 'services/ad_service.dart';
import 'services/sound_service.dart';
import 'screens/home_screen.dart';
import 'l10n/app_localizations.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize services
  await PersistenceService().initialize();
  await AdService().initialize();
  await SoundService().initialize();

  // Initialize level manager
  LevelManager().initialize();

  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  runApp(const LaserEscapeApp());
}

class LaserEscapeApp extends StatelessWidget {
  const LaserEscapeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(
          create: (_) => LifeManager()..initialize(),
        ),
        ChangeNotifierProvider(
          create: (_) => ItemManager()..initialize(),
        ),
      ],
      child: MaterialApp(
        title: 'Laser Escape',
        debugShowCheckedModeBanner: false,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: const [
          Locale('en'),
          Locale('ko'),
        ],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(
            seedColor: const Color(0xFFFF0040),
            brightness: Brightness.dark,
          ),
          useMaterial3: true,
        ),
        home: const HomeScreen(),
      ),
    );
  }
}
