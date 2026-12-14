import 'package:material_ui/material_ui.dart';

import '../ui/home/home_screen.dart';

class SolarHomeApp extends StatelessWidget {
  const SolarHomeApp({super.key});

  static const _seed = Color(0xFF2F7D5B);

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'Solar Home',
    debugShowCheckedModeBanner: false,
    theme: _theme(Brightness.light),
    darkTheme: _theme(Brightness.dark),
    home: const HomeScreen(),
  );

  static ThemeData _theme(Brightness brightness) => ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: _seed, brightness: brightness),
    cardTheme: const CardThemeData(elevation: 0),
  );
}
