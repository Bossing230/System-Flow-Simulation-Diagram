import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:syd/screens/simulation_screen.dart';

void main() {
  runApp(const SysFlowApp());
}

class SysFlowApp extends StatelessWidget {
  const SysFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SysFlow Monitor v2',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        brightness: Brightness.dark,
        scaffoldBackgroundColor: AppColors.bg0,
        textTheme: GoogleFonts.dmSansTextTheme(
          ThemeData.dark().textTheme,
        ),
        colorScheme: const ColorScheme.dark(
          primary: AppColors.accent,
          surface: AppColors.bg1,
        ),
      ),
      home: const SimulationScreen(),
    );
  }
}

class AppColors {
  static const Color accent = Color(0xFF00E5FF);
  static const Color accent2 = Color(0xFF7C4DFF);
  static const Color accent3 = Color(0xFFFF6B35);
  static const Color warn = Color(0xFFFFB300);
  static const Color ok = Color(0xFF00E676);
  static const Color bg0 = Color(0xFF080C10);
  static const Color bg1 = Color(0xFF0D1117);
  static const Color bg2 = Color(0xFF111820);
  static const Color bg3 = Color(0xFF18222E);
  static const Color border = Color(0x2600E5FF);
  static const Color textPrimary = Color(0xFFC8D8E8);
  static const Color textMuted = Color(0xFF5A7A90);
}