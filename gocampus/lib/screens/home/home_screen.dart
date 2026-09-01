import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../services/user_service.dart';

import 'layout/main_layout.dart';
import 'mode1_convoyeur.dart';
import 'mode2_convoye.dart';
import 'historique_screen.dart';
import 'dashboard_screen.dart';
import 'notifications_screen.dart';
import 'options_screen.dart';

class HomeScreen extends StatefulWidget {
  final UserModel? user;

  const HomeScreen({
    super.key,
    this.user,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final UserService _userService = UserService();
  int _selectedIndex = 2;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<UserModel?>(
      stream: _userService.currentUserStream(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting && widget.user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        final UserModel? user = snapshot.data ?? widget.user;

        if (user == null) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }

        return MainLayout(
          user: user,
          selectedIndex: _selectedIndex,
          onNavigationChanged: (index) {
            if (!mounted) return;
            setState(() {
              _selectedIndex = index;
            });
          },
          child: _buildPage(user),
        );
      },
    );
  }

  Widget _buildPage(UserModel user) {
    switch (_selectedIndex) {
      case 0:
        return HistoriqueScreen(user: user);
      case 1:
        return DashboardScreen(user: user);
      case 2:
        if (user.modeActuel == 'convoyeur') {
          return Mode1Convoyeur(user: user);
        }
        return Mode2Convoye(user: user);
      case 3:
        return NotificationsScreen(user: user);
      case 4:
        return OptionsScreen(user: user);
      default:
        return Mode2Convoye(user: user);
    }
  }
}