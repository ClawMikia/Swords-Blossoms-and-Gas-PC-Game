import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:window_manager/window_manager.dart';

import 'app.dart';
import 'remote/remote_bridge.dart';
import 'core/autoplay.dart';
import 'core/gfx.dart';
import 'platform/display.dart';
import 'screens/title_screen.dart';
import 'ui/android_responsive.dart';
import 'ui/kit.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
    await windowManager.ensureInitialized();
  }
  if (Platform.isAndroid) {
    await SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }
  await App.init();
  Gfx.init(() => App.save); // graphics preset (Auto-detect uses the benchmark result)
  AutoPlay.init(() => App.save); // Settings > Automation switches
  runApp(RemoteHost(child: const SwordsBlossomsGasApp()));
  RemoteBridge.start();
  Display
      .init(); // saved fullscreen / window size, F11 and the mouse lock (Windows)
}

class SwordsBlossomsGasApp extends StatelessWidget {
  const SwordsBlossomsGasApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'S.A.O (鞘 · 桜 · 汚)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: Pal.ink,
        colorScheme:
            const ColorScheme.dark(primary: Pal.sakura, secondary: Pal.gold),
        sliderTheme: const SliderThemeData(
            activeTrackColor: Pal.sakura,
            thumbColor: Pal.gold,
            inactiveTrackColor: Color(0xFF4A3A40)),
      ),
      builder: (context, child) {
        final app = child ?? const SizedBox.shrink();
        return Platform.isAndroid ? AndroidResponsiveViewport(child: app) : app;
      },
      home: const TitleScreen(),
    );
  }
}

/// Exit helper used by the title screen.
void quitGame() => SystemNavigator.pop();
