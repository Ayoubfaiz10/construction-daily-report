import 'package:flutter/material.dart';

import 'screens/daily_report_screen.dart';

void main() {
  runApp(const ConstructionReportApp());
}

class ConstructionReportApp extends StatelessWidget {
  const ConstructionReportApp({super.key});

  @override
  Widget build(BuildContext context) {
    final ColorScheme colorScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFFB45309),
      primary: const Color(0xFFB45309),
    );

    return MaterialApp(
      title: 'Construction Daily Report',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: colorScheme,
        scaffoldBackgroundColor: const Color(0xFFF6F4EF),
        appBarTheme: AppBarTheme(
          backgroundColor: const Color(0xFFF6F4EF),
          foregroundColor: colorScheme.onSurface,
        ),
        sliderTheme: const SliderThemeData(
          activeTrackColor: Color(0xFFB45309),
          thumbColor: Color(0xFFB45309),
          inactiveTrackColor: Color(0xFFD9CBB2),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide.none,
          ),
        ),
      ),
      home: const DailyReportScreen(),
    );
  }
}
