import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AproposScreen extends StatefulWidget {
  const AproposScreen({super.key});

  @override
  State<AproposScreen> createState() => _AproposScreenState();
}

class _AproposScreenState extends State<AproposScreen> {
  String _version = '1.0.0';
  String _buildNumber = '1';

  @override
  void initState() {
    super.initState();
    _loadAppInfo();
  }

  Future<void> _loadAppInfo() async {
    try {
      final info = await PackageInfo.fromPlatform();
      setState(() {
        _version = info.version;
        _buildNumber = info.buildNumber;
      });
    } catch (_) {
      // Conserve les valeurs par défaut en cas d'erreur sur web/desktop non configuré
    }
  }

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Impossible d\'ouvrir le lien')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      appBar: AppBar(
        title: const Text('À propos'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
        child: Column(
          children: [
            // --- Logo de l'application ---
            Container(
              width: 100,
              height: 100,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: colors.primary.withOpacity(0.2),
                    blurRadius: 20,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(25),
                child: Image.asset(
                  'assets/img/app_icon.jpeg',
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      color: colors.primary,
                      child: const Icon(
                        Icons.directions_car_rounded,
                        color: Colors.white,
                        size: 50,
                      ),
                    );
                  },
                ),
              ),
            ),

            const SizedBox(height: 20),

            // --- Nom & Slogan ---
            Text(
              'GoCampus',
              style: TextStyle(
                fontSize: 28,
                fontWeight: FontWeight.bold,
                color: colors.onSurface,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'La mobilité étudiante simplifiée.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 15,
                color: colors.onSurface.withOpacity(0.65),
              ),
            ),

            const SizedBox(height: 25),

            // --- Card Descriptif ---
            Card(
              elevation: 0,
              color: isDark ? colors.surfaceContainerHighest : colors.surfaceContainerLow,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'GoCampus est la plateforme de covoiturage et de convoyage conçue pour faciliter le déplacement quotidien des étudiants en toute sécurité.',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    height: 1.5,
                    color: colors.onSurface,
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            // --- Section Informations ---
            _buildInfoCard(
              context,
              icon: Icons.info_outline,
              title: 'Version',
              value: 'v$_version ($_buildNumber)',
            ),
            _buildInfoCard(
              context,
              icon: Icons.groups_outlined,
              title: 'Cible',
              value: 'Étudiants & Campus',
            ),
            _buildInfoCard(
              context,
              icon: Icons.route_outlined,
              title: 'Service',
              value: 'Covoiturage Universitaire',
            ),

            const SizedBox(height: 15),
            const Divider(),
            const SizedBox(height: 10),

            // --- Section Liens Utiles ---
            _buildActionTile(
              context,
              icon: Icons.email_outlined,
              title: 'Contacter le support',
              onTap: () => _launchUrl('mailto:support@gocampus.com'),
            ),
            _buildActionTile(
              context,
              icon: Icons.privacy_tip_outlined,
              title: 'Politique de confidentialité',
              onTap: () => _launchUrl('https://gocampus.com/privacy'),
            ),
            _buildActionTile(
              context,
              icon: Icons.description_outlined,
              title: 'Conditions d\'utilisation',
              onTap: () => _launchUrl('https://gocampus.com/terms'),
            ),

            const SizedBox(height: 30),

            // --- Copyright ---
            Text(
              '© ${DateTime.now().year} GoCampus. Tous droits réservés.',
              style: TextStyle(
                fontSize: 12,
                color: colors.onSurface.withOpacity(0.4),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: theme.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: colors.outline.withOpacity(0.1),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, color: colors.primary, size: 22),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              title,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: colors.onSurface,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              color: colors.onSurface.withOpacity(0.65),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required VoidCallback onTap,
  }) {
    final colors = Theme.of(context).colorScheme;

    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 8),
      leading: Icon(icon, color: colors.primary),
      title: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500),
      ),
      trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 16),
      onTap: onTap,
    );
  }
}