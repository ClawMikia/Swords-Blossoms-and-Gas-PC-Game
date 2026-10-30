import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'platform/display.dart';
import 'screens/title_screen.dart';
import 'ui/kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await App.init();
  runApp(const SwordsBlossomsGasApp());
  Display.init(); // saved fullscreen / window size, F11 and the mouse lock (Windows)
}

class SwordsBlossomsGasApp extends StatelessWidget {
  const SwordsBlossomsGasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Swords, Blossoms, and Gas',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Pal.ink,
        colorScheme: const ColorScheme.dark(primary: Pal.sakura, secondary: Pal.gold),
        sliderTheme: const SliderThemeData(activeTrackColor: Pal.sakura, thumbColor: Pal.gold, inactiveTrackColor: Color(0xFF4A3A40)),
      ),
      home: const TitleScreen(),
    );
  }
}

/// Exit helper used by the title screen.
void quitGame() => SystemNavigator.pop();
