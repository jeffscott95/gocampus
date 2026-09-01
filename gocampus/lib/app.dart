import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import 'config/app_theme.dart';
import 'screens/description/description.dart';
import 'screens/home/home_screen.dart';

class GoCampusApp extends StatelessWidget {
  const GoCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'GoCampus',

      debugShowCheckedModeBanner: false,

      // THÈME CLAIR
      theme: AppTheme.lightTheme,

      // THÈME SOMBRE
      darkTheme: AppTheme.darkTheme,

      // THÈME DU TÉLÉPHONE
      themeMode: ThemeMode.system,

      // PAGE DE DÉMARRAGE
      home: const StartScreen(),
    );
  }
}

// ============================================================
// PAGE DE DÉMARRAGE
// ============================================================

class StartScreen extends StatelessWidget {
  const StartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final User? user =
        FirebaseAuth.instance.currentUser;

    // UTILISATEUR DÉJÀ CONNECTÉ
    if (user != null) {
      return const HomeScreen();
    }

    // UTILISATEUR NON CONNECTÉ
    return const DescriptionScreen();
  }
}