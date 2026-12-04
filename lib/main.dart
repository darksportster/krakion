import 'package:flutter/material.dart';
import 'package:krakion_flutter/controllers/game_controller.dart';
import 'package:krakion_flutter/screens/game_screen.dart';
import 'package:krakion_flutter/services/api_client.dart';
import 'package:krakion_flutter/services/sound_service.dart';
import 'package:krakion_flutter/services/storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final storage = StorageService(prefs);
  final api = KrakionApiClient(
    getPlayerId: () async => storage.getPlayerId(),
    setPlayerId: storage.setPlayerId,
  );
  final sound = SoundService();
  final controller = GameController(
    storage: storage,
    api: api,
    sound: sound,
  );

  runApp(KrakionApp(controller: controller));
}

class KrakionApp extends StatelessWidget {
  const KrakionApp({super.key, required this.controller, this.showSplash = true});

  final GameController controller;
  final bool showSplash;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Krakion: Krill Word Trivia',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF050A14),
        fontFamily: 'VT323',
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF4DE3FF),
          secondary: Color(0xFFFF5D8F),
          surface: Color(0xFF050A14),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFFE8F1FF),
            side: const BorderSide(color: Color(0x664DE3FF)),
            shape: const RoundedRectangleBorder(),
            textStyle: const TextStyle(fontFamily: 'VT323', fontSize: 18),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Color(0x804DE3FF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Color(0x804DE3FF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.zero,
            borderSide: BorderSide(color: Color(0xFF4DE3FF), width: 2),
          ),
          hintStyle: TextStyle(
            fontFamily: 'VT323',
            fontSize: 20,
            color: Color(0xFF7D93B8),
          ),
        ),
      ),
      home: GameScreen(controller: controller, showSplash: showSplash),
    );
  }
}
