import 'dart:async';

import 'package:flutter/material.dart';

import '../../../models/user_model.dart';
import '../../../services/user_service.dart';
import '../../../services/notification_service.dart';
import '../../../services/local_notification_service.dart';
import '../../../utils/photo_helper.dart';

import '../menu/aide_screen.dart';
import '../menu/apropos_screen.dart';
import '../menu/commentaire_screen.dart';
import '../menu/evaluation_screen.dart';
import '../menu/profile_screen.dart';

class MainLayout extends StatefulWidget {
  final UserModel user;
  final int selectedIndex;
  final ValueChanged<int> onNavigationChanged;
  final Widget child;

  const MainLayout({
    super.key,
    required this.user,
    required this.selectedIndex,
    required this.onNavigationChanged,
    required this.child,
  });

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  final UserService _userService = UserService();

  // NOUVEAU : service de notifications, pour le badge de compteur.
  final NotificationService _notificationService = NotificationService();

  // NOUVEAU : écoute des nouvelles notifications pour déclencher
  // un popup système (notification locale). MainLayout reste monté
  // tant que l'utilisateur navigue dans l'app, c'est donc l'endroit
  // le plus fiable pour garder cette écoute active.
  StreamSubscription<dynamic>? _notifSubscription;

  bool _showModeMenu = false;

  @override
  void initState() {
    super.initState();

    LocalNotificationService.initialiser();

    _notifSubscription =
        _notificationService.ecouterNouvellesNotifications(
      onNouvelle: (titre, message) {
        LocalNotificationService.afficher(
          titre: titre,
          message: message,
        );
      },
    );
  }

  @override
  void dispose() {
    _notifSubscription?.cancel();
    super.dispose();
  }

  void _onTabSelected(int index) {
    setState(() {
      _showModeMenu = false;
    });
    widget.onNavigationChanged(index);
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.user;

    return Scaffold(
      drawer: _buildDrawer(context, currentUser),
      body: Column(
        children: [
          _buildTopBar(context),
          Expanded(
            child: Stack(
              children: [
                widget.child,
                if (_showModeMenu)
                  Positioned.fill(
                    child: GestureDetector(
                      onTap: () {
                        setState(() {
                          _showModeMenu = false;
                        });
                      },
                      behavior: HitTestBehavior.translucent,
                      child: Container(color: Colors.transparent),
                    ),
                  ),
                if (_showModeMenu) _buildModeMenu(context, currentUser),
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNavigation(context, currentUser),
    );
  }

  // ============================================================
  // NOUVEAU : BADGE DE NOTIFICATIONS NON LUES
  // ============================================================
  //
  // Enveloppe une icône avec un petit badge rouge affichant le
  // nombre de notifications non lues (rien si 0).

  Widget _badgeNotifications({
    required Widget enfant,
  }) {
    return StreamBuilder<int>(
      stream: _notificationService.getNombreNotificationsNonLues(),
      builder: (context, snapshot) {
        final int nombre = snapshot.data ?? 0;

        if (nombre <= 0) {
          return enfant;
        }

        return Stack(
          clipBehavior: Clip.none,
          children: [
            enfant,
            Positioned(
              right: 0,
              top: 0,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 5,
                  vertical: 1,
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                decoration: BoxDecoration(
                  color: Colors.red,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(
                    color: Theme.of(context).scaffoldBackgroundColor,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    nombre > 9 ? '9+' : '$nombre',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 9,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      bottom: false,
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          border: Border(
            bottom: BorderSide(
              color: colors.onSurface.withOpacity(0.08),
            ),
          ),
        ),
        child: Row(
          children: [
            Builder(
              builder: (context) {
                return IconButton(
                  onPressed: () => Scaffold.of(context).openDrawer(),
                  icon: const Icon(Icons.menu_rounded),
                  tooltip: 'Menu',
                );
              },
            ),
            const Expanded(
              child: Text(
                'GoCampus',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            // NOUVEAU : badge sur la cloche de la barre du haut.
            _badgeNotifications(
              enfant: IconButton(
                onPressed: () => _onTabSelected(3),
                icon: const Icon(Icons.notifications_none_rounded),
                tooltip: 'Notifications',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDrawer(BuildContext context, UserModel user) {
    final colors = Theme.of(context).colorScheme;

    return Drawer(
      width: MediaQuery.of(context).size.width * 0.82,
      child: SafeArea(
        child: Column(
          children: [
            // FIX: la photo (et le nom/email, au même endroit) sont
            // maintenant lues depuis un StreamBuilder en temps réel
            // au lieu de "user.photoUrl" figé au moment où
            // MainLayout a été construit. Avant, changer sa photo
            // depuis ProfileScreen ne se répercutait pas ici tant
            // que le widget parent ne repassait pas un UserModel
            // frais.
            StreamBuilder<UserModel?>(
              stream: _userService.currentUserStream(),
              builder: (context, snapshot) {
                final UserModel utilisateurAffiche =
                    snapshot.data ?? user;

                final String? photoUrl =
                    utilisateurAffiche.photoUrl;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(20, 25, 20, 20),
                  decoration: BoxDecoration(
                    color: colors.primary.withOpacity(0.08),
                    border: Border(
                      bottom: BorderSide(
                        color: colors.onSurface.withOpacity(0.08),
                      ),
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Builder(
                        builder: (context) {
                          // FIX: buildPhotoProvider() gère le
                          // Base64 (Firestore) et les anciennes
                          // URL réseau.
                          final ImageProvider? photoProvider =
                              buildPhotoProvider(photoUrl);

                          return CircleAvatar(
                            radius: 34,
                            backgroundColor:
                                colors.primary.withOpacity(0.15),
                            backgroundImage: photoProvider,
                            child: photoProvider == null
                                ? Icon(
                                    Icons.person_rounded,
                                    size: 38,
                                    color: colors.primary,
                                  )
                                : null,
                          );
                        },
                      ),
                      const SizedBox(height: 12),
                      Text(
                        utilisateurAffiche.nom.isEmpty
                            ? 'Utilisateur'
                            : utilisateurAffiche.nom,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        utilisateurAffiche.email,
                        style: TextStyle(
                          fontSize: 12,
                          color: colors.onSurface.withOpacity(0.55),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              },
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(vertical: 10),
                children: [
                  _drawerItem(
                    context,
                    icon: Icons.person_outline_rounded,
                    title: 'Mon profil',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => ProfileScreen(user: user),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.help_outline_rounded,
                    title: 'Aide',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => AideScreen(user: user),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.comment_outlined,
                    title: 'Commentaires',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const CommentaireScreen(),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.info_outline_rounded,
                    title: 'À propos',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const AproposScreen(),
                        ),
                      );
                    },
                  ),
                  _drawerItem(
                    context,
                    icon: Icons.star_outline_rounded,
                    title: 'Évaluez-nous',
                    onTap: () {
                      Navigator.pop(context);
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const EvaluationScreen(),
                        ),
                      );
                    },
                  ),
                  const Divider(height: 30),
                  _drawerItem(
                    context,
                    icon: Icons.settings_outlined,
                    title: 'Paramètres',
                    onTap: () {
                      Navigator.pop(context);
                      _onTabSelected(4);
                    },
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                'GoCampus • Version 1.0.0',
                style: TextStyle(
                  fontSize: 11,
                  color: colors.onSurface.withOpacity(0.40),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _drawerItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      leading: Icon(icon, color: colors.onSurface.withOpacity(0.70)),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      trailing: Icon(
        Icons.chevron_right_rounded,
        size: 20,
        color: colors.onSurface.withOpacity(0.30),
      ),
      onTap: onTap,
    );
  }

  Widget _buildBottomNavigation(BuildContext context, UserModel user) {
    final colors = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return SafeArea(
      top: false,
      child: Container(
        height: 72,
        decoration: BoxDecoration(
          color: theme.scaffoldBackgroundColor,
          border: Border(
            top: BorderSide(
              color: colors.onSurface.withOpacity(0.08),
            ),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.08),
              blurRadius: 12,
              offset: const Offset(0, -3),
            ),
          ],
        ),
        child: Row(
          children: [
            Expanded(
              child: _bottomItem(
                context,
                icon: Icons.history_rounded,
                label: 'Historique',
                selected: widget.selectedIndex == 0,
                onTap: () => _onTabSelected(0),
              ),
            ),
            Expanded(
              child: _bottomItem(
                context,
                icon: Icons.dashboard_outlined,
                label: 'Activité',
                selected: widget.selectedIndex == 1,
                onTap: () => _onTabSelected(1),
              ),
            ),
            Expanded(
              child: _modeButton(context, user),
            ),
            Expanded(
              // NOUVEAU : badge sur la cloche de la barre du bas.
              child: _bottomItemAvecBadge(
                context,
                icon: Icons.notifications_none_rounded,
                label: 'Notifications',
                selected: widget.selectedIndex == 3,
                onTap: () => _onTabSelected(3),
              ),
            ),
            Expanded(
              child: _bottomItem(
                context,
                icon: Icons.settings_outlined,
                label: 'Paramètres',
                selected: widget.selectedIndex == 4,
                onTap: () => _onTabSelected(4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton(BuildContext context, UserModel user) {
    final colors = Theme.of(context).colorScheme;
    final bool isConvoyeur = user.modeActuel == 'convoyeur';

    return GestureDetector(
      onTap: () {
        setState(() {
          _showModeMenu = !_showModeMenu;
        });
      },
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 45,
            height: 45,
            decoration: BoxDecoration(
              color: colors.primary,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: colors.primary.withOpacity(0.30),
                  blurRadius: 10,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Icon(
              isConvoyeur ? Icons.two_wheeler_rounded : Icons.school_rounded,
              color: Colors.white,
              size: 23,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isConvoyeur ? 'Convoyeur' : 'Convoyé',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.bold,
              color: colors.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildModeMenu(BuildContext context, UserModel user) {
    final colors = Theme.of(context).colorScheme;

    return Positioned(
      left: 0,
      right: 0,
      bottom: 12,
      child: Center(
        child: Material(
          elevation: 12,
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Theme.of(context).cardColor,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: colors.onSurface.withOpacity(0.08),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.18),
                  blurRadius: 20,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _modeOption(
                  context,
                  icon: Icons.school_rounded,
                  title: 'Convoyé',
                  selected: user.modeActuel == 'convoye',
                  color: colors.primary,
                  onTap: () => _changeMode(user, 'convoye'),
                ),
                const SizedBox(width: 8),
                _modeOption(
                  context,
                  icon: Icons.two_wheeler_rounded,
                  title: 'Convoyeur',
                  selected: user.modeActuel == 'convoyeur',
                  color: colors.secondary,
                  onTap: () => _changeMode(user, 'convoyeur'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _modeOption(
    BuildContext context, {
    required IconData icon,
    required String title,
    required bool selected,
    required Color color,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
        decoration: BoxDecoration(
          color: selected ? color.withOpacity(0.12) : Colors.transparent,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? color.withOpacity(0.30) : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: selected ? color : colors.onSurface.withOpacity(0.55),
            ),
            const SizedBox(height: 5),
            Text(
              title,
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                color: selected ? color : colors.onSurface.withOpacity(0.65),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _changeMode(UserModel currentUser, String newMode) async {
    try {
      // Change le mode uniquement si nécessaire
      if (currentUser.modeActuel != newMode) {
        await _userService.changeMode(newMode);
      }

      if (!mounted) return;

      setState(() {
        _showModeMenu = false;
      });

      // Navigue toujours vers la page du mode sélectionné,
      // même si ce mode est déjà actif.
      _onTabSelected(2);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Impossible de changer de mode.'),
        ),
      );
    }
  }

  Widget _bottomItem(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
            decoration: BoxDecoration(
              color: selected
                  ? colors.primary.withOpacity(0.10)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Icon(
              icon,
              size: 22,
              color: selected
                  ? colors.primary
                  : colors.onSurface.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected
                  ? colors.primary
                  : colors.onSurface.withOpacity(0.55),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }

  // NOUVEAU : variante de _bottomItem avec badge, réservée à
  // l'onglet Notifications.
  Widget _bottomItemAvecBadge(
    BuildContext context, {
    required IconData icon,
    required String label,
    required bool selected,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return InkWell(
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          _badgeNotifications(
            enfant: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              padding: const EdgeInsets.symmetric(
                horizontal: 11,
                vertical: 5,
              ),
              decoration: BoxDecoration(
                color: selected
                    ? colors.primary.withOpacity(0.10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Icon(
                icon,
                size: 22,
                color: selected
                    ? colors.primary
                    : colors.onSurface.withOpacity(0.55),
              ),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            style: TextStyle(
              fontSize: 9.5,
              fontWeight: selected ? FontWeight.bold : FontWeight.normal,
              color: selected
                  ? colors.primary
                  : colors.onSurface.withOpacity(0.55),
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}