import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'firebase_options.dart';
import 'models/user_model.dart';
import 'providers/theme_provider.dart';
import 'config/app_theme.dart';

import 'screens/auth/auth_screen.dart';
import 'screens/home/home_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ============================================================
  // INITIALISATION FIREBASE
  // ============================================================

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // ============================================================
  // LANCEMENT DE L'APPLICATION
  // ============================================================

  runApp(
    ChangeNotifierProvider(
      create: (_) => ThemeProvider(),
      child: const GoCampusApp(),
    ),
  );
}

// ============================================================
// APPLICATION GOCAMPUS
// ============================================================

class GoCampusApp extends StatelessWidget {
  const GoCampusApp({super.key});

  @override
  Widget build(BuildContext context) {
    final themeProvider = context.watch<ThemeProvider>();

    return MaterialApp(
      // ==========================================================
      // CONFIGURATION GÉNÉRALE
      // ==========================================================

      debugShowCheckedModeBanner: false,

      title: 'GoCampus',

      // ==========================================================
      // THÈME CLAIR
      // ==========================================================
      //
      // IMPORTANT :
      // On utilise maintenant AppTheme.lightTheme
      // au lieu de recréer un ThemeData ici.
      //

      theme: AppTheme.lightTheme,

      // ==========================================================
      // THÈME SOMBRE
      // ==========================================================

      darkTheme: AppTheme.darkTheme,

      // ==========================================================
      // THÈME ACTUEL
      // ==========================================================
      //
      // Ton ThemeProvider continue de gérer :
      // - mode clair
      // - mode sombre
      // - mode système
      //

      themeMode: themeProvider.themeMode,

      // ==========================================================
      // PAGE DE DÉMARRAGE
      // ==========================================================

      home: StreamBuilder<User?>(
        stream: FirebaseAuth.instance.authStateChanges(),

        builder: (context, snapshot) {
          // ======================================================
          // VÉRIFICATION DE L'AUTHENTIFICATION
          // ======================================================

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Scaffold(
              body: Center(
                child: CircularProgressIndicator(),
              ),
            );
          }

          final firebaseUser = snapshot.data;

          // ======================================================
          // UTILISATEUR CONNECTÉ
          // ======================================================

          if (firebaseUser != null) {
            return StreamBuilder<
                DocumentSnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(firebaseUser.uid)
                  .snapshots(),

              builder: (context, userSnapshot) {
                // ==================================================
                // CHARGEMENT DU PROFIL
                // ==================================================

                if (userSnapshot.connectionState ==
                    ConnectionState.waiting) {
                  return const Scaffold(
                    body: Center(
                      child: CircularProgressIndicator(),
                    ),
                  );
                }

                // ==================================================
                // PROFIL TROUVÉ
                // ==================================================

                if (userSnapshot.hasData &&
                    userSnapshot.data != null &&
                    userSnapshot.data!.exists) {
                  final userModel =
                      UserModel.fromFirestore(
                    userSnapshot.data!,
                  );

                  return HomeScreen(
                    user: userModel,
                  );
                }

                // ==================================================
                // UTILISATEUR FIREBASE MAIS PROFIL ABSENT
                // ==================================================

                return const AuthScreen();
              },
            );
          }

          // ======================================================
          // UTILISATEUR NON CONNECTÉ
          // ======================================================

          return const AuthScreen();
        },
      ),
    );
  }
}