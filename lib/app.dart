import 'package:flutter/material.dart';

import 'screens/home_screen.dart';

class AurenApp extends StatelessWidget {
  const AurenApp({super.key});
  static const forest = Color(0xFF173A2E);
  static const leaf = Color(0xFF9BCB91);
  static const gold = Color(0xFFE8C77A);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AUREN',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: forest, brightness: Brightness.light),
        scaffoldBackgroundColor: const Color(0xFFF5F5ED),
        fontFamily: 'Roboto',
        cardTheme: CardTheme(elevation: 0, color: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22))),
      ),
      home: const HomeScreen(),
    );
  }
}
