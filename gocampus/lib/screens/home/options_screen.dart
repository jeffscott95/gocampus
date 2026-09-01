import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../../models/user_model.dart';
import '../../providers/theme_provider.dart';
import '../auth/auth_screen.dart';

class OptionsScreen extends StatefulWidget {
  final UserModel user;

  const OptionsScreen({
    super.key,
    required this.user,
  });

  @override
  State<OptionsScreen> createState() => _OptionsScreenState();
}

class _OptionsScreenState extends State<OptionsScreen> {
  bool _locationEnabled = true;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
      children: [
        // En-tête
        const Text(
          'Paramètres',
          style: TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Personnalisez votre expérience GoCampus.',
          style: TextStyle(
            fontSize: 14,
            color: colors.onSurface.withOpacity(0.55),
          ),
        ),
        

        const SizedBox(height: 25),

        // Section Apparence
        _sectionTitle(context, 'Apparence'),
        const SizedBox(height: 8),
        _optionTile(
          context,
          icon: Icons.palette_outlined,
          title: 'Thème',
          subtitle: _themeSubtitle(context),
          onTap: () => _showThemeDialog(context),
        ),
        const SizedBox(height: 8),
        _optionTile(
          context,
          icon: Icons.language_rounded,
          title: 'Langue',
          subtitle: 'Français',
          onTap: () => _showLanguageDialog(context),
        ),

        const SizedBox(height: 25),

        // Section Localisation
        _sectionTitle(context, 'Localisation'),
        const SizedBox(height: 8),
        _optionTile(
          context,
          icon: Icons.location_on_outlined,
          title: 'Localisation',
          subtitle: 'Utiliser ma position pour les trajets',
          trailing: Switch.adaptive(
            value: _locationEnabled,
            onChanged: (value) => setState(() => _locationEnabled = value),
          ),
          onTap: () => setState(() => _locationEnabled = !_locationEnabled),
        ),

        const SizedBox(height: 25),

        // Section Sécurité
        _sectionTitle(context, 'Sécurité et confidentialité'),
        const SizedBox(height: 8),
        _optionTile(
          context,
          icon: Icons.lock_outline_rounded,
          title: 'Sécurité du compte',
          subtitle: 'Gérer la sécurité de votre compte',
          onTap: () => _showSecurityDialog(context),
        ),
        const SizedBox(height: 8),
        _optionTile(
          context,
          icon: Icons.privacy_tip_outlined,
          title: 'Confidentialité',
          subtitle: 'Gérer vos données personnelles',
          onTap: () => _showPrivacyDialog(context),
        ),

        const SizedBox(height: 30),

        // Bouton Déconnexion
        Container(
          decoration: BoxDecoration(
            color: Colors.red.withOpacity(0.08),
            borderRadius: BorderRadius.circular(15),
          ),
          child: ListTile(
            leading: const Icon(Icons.logout_rounded, color: Colors.red),
            title: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('Se déconnecter de GoCampus'),
            onTap: () => _showLogoutDialog(context),
          ),
        ),

        const SizedBox(height: 25),

        // Pied de page
        Center(
          child: Text(
            'GoCampus • Version 1.0.0',
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurface.withOpacity(0.40),
            ),
          ),
        ),
      ],
    );
  }

  Widget _sectionTitle(BuildContext context, String title) {
    return Text(
      title.toUpperCase(),
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        letterSpacing: 1,
        color: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _optionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
    Widget? trailing,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Material(
      color: Theme.of(context).cardColor,
      borderRadius: BorderRadius.circular(15),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: colors.primary, size: 22),
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurface.withOpacity(0.50),
                      ),
                    ),
                  ],
                ),
              ),
              trailing ??
                  Icon(
                    Icons.chevron_right_rounded,
                    color: colors.onSurface.withOpacity(0.35),
                  ),
            ],
          ),
        ),
      ),
    );
  }

  String _themeSubtitle(BuildContext context) {
    final themeMode = context.watch<ThemeProvider>().themeMode;
    switch (themeMode) {
      case ThemeMode.light:
        return 'Thème clair';
      case ThemeMode.dark:
        return 'Thème sombre';
      case ThemeMode.system:
        return 'Automatique';
    }
  }

  void _showThemeDialog(BuildContext context) {
    final theme = Theme.of(context);

    showModalBottomSheet(
      context: context,
      backgroundColor: theme.scaffoldBackgroundColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(25)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Thème',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Choisissez l’apparence de GoCampus.',
                  style: TextStyle(
                    color: theme.colorScheme.onSurface.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 20),
                _themeChoice(
                  context,
                  icon: Icons.light_mode_outlined,
                  title: 'Clair',
                  mode: ThemeMode.light,
                ),
                _themeChoice(
                  context,
                  icon: Icons.dark_mode_outlined,
                  title: 'Sombre',
                  mode: ThemeMode.dark,
                ),
                _themeChoice(
                  context,
                  icon: Icons.brightness_auto_outlined,
                  title: 'Automatique',
                  mode: ThemeMode.system,
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _themeChoice(
    BuildContext context, {
    required IconData icon,
    required String title,
    required ThemeMode mode,
  }) {
    final themeProvider = context.read<ThemeProvider>();
    final isSelected = themeProvider.themeMode == mode;

    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      trailing: isSelected
          ? Icon(
              Icons.check_circle_rounded,
              color: Theme.of(context).colorScheme.primary,
            )
          : const Icon(Icons.chevron_right_rounded),
      onTap: () async {
        await themeProvider.setTheme(mode);
        if (context.mounted) Navigator.pop(context);
      },
    );
  }

  void _showUniversityDialog(BuildContext context) {
    final universities = [
      'Université de Lomé',
      'Université de Kara',
      'ESGIS',
      'IAEC',
      'ISDI',
      'ESIBA',
      'Autre',
    ];

    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Text(
                  'Mon université',
                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                ),
              ),
              ...universities.map(
                (university) => ListTile(
                  leading: const Icon(Icons.school_outlined),
                  title: Text(university),
                  onTap: () {
                    Navigator.pop(context);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text('Université sélectionnée : $university'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showLanguageDialog(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(20),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Langue',
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              ListTile(
                leading: const Text('🇫🇷', style: TextStyle(fontSize: 24)),
                title: const Text('Français'),
                trailing: const Icon(Icons.check),
                onTap: () => Navigator.pop(context),
              ),
              ListTile(
                leading: const Text('🇬🇧', style: TextStyle(fontSize: 24)),
                title: const Text('English'),
                onTap: () => Navigator.pop(context),
              ),
            ],
          ),
        );
      },
    );
  }

  void _showSecurityDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sécurité du compte'),
        content: const Text(
          'La gestion du mot de passe et des informations de sécurité sera disponible ici.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  void _showPrivacyDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confidentialité'),
        content: const Text(
          'Vos données personnelles sont utilisées uniquement pour permettre le fonctionnement de GoCampus et des services de convoyage.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _logout(BuildContext context) async {
    try {
      await FirebaseAuth.instance.signOut();
      if (!context.mounted) return;

      Navigator.of(context).pushAndRemoveUntil(
        MaterialPageRoute(builder: (context) => const AuthScreen()),
        (route) => false,
      );
    } catch (e) {
      if (!context.mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Erreur lors de la déconnexion.'),
        ),
      );
    }
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(dialogContext);
              _logout(context);
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
  }
}