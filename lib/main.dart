import 'package:flutter/material.dart';
import 'package:weather_app/weather_screen.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        colorScheme:
            ColorScheme.fromSeed(
              seedColor: const Color(0xFF8AA6C8), // icy steel blue
              brightness: Brightness.dark,
            ).copyWith(
              primary: const Color(0xFF8AA6C8),
              secondary: const Color(0xFFB18C57), // leather-gold accent
              surface: const Color(0xFF0B0E14),
            ),
        scaffoldBackgroundColor: const Color(0xFF05070B),
        textTheme: ThemeData.dark().textTheme.apply(
          fontFamily: 'monospace',
          bodyColor: const Color(0xFFE8EEF7),
          displayColor: const Color(0xFFE8EEF7),
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: Color(0x66000000),
          surfaceTintColor: Colors.transparent,
          foregroundColor: Color(0xFFE8EEF7),
          elevation: 0,
        ),
        cardTheme: const CardThemeData(
          color: Color(0xAA0B0E14),
          elevation: 10,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(14)),
            side: BorderSide(color: Color(0x338AA6C8), width: 1),
          ),
        ),
      ),
      home: const WeatherScreen(),
    );
  }
}
