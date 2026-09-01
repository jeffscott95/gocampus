import 'package:flutter/material.dart';
import '../../../models/user_model.dart';

class AideScreen extends StatefulWidget {
  final UserModel user;

  const AideScreen({
    super.key,
    required this.user,
  });

  @override
  State<AideScreen> createState() => _AideScreenState();
}

class _AideScreenState extends State<AideScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  final List<Map<String, dynamic>> _faqItems = const [
    {
      'icon': Icons.route_rounded,
      'title': 'Comment fonctionne GoCampus ?',
      'subtitle': 'Découvrez le fonctionnement général.',
      'response':
          'GoCampus met en relation les étudiants effectuant le même trajet. Vous pouvez soit rechercher un trajet disponible en tant que passager (convoyé), soit proposer les places libres de votre véhicule en tant que conducteur (convoyeur).',
    },
    {
      'icon': Icons.school_rounded,
      'title': 'Mode convoyé',
      'subtitle': 'Trouvez un étudiant qui propose un trajet.',
      'response':
          'Basculez votre profil en "Convoyé", renseignez votre point de départ et votre destination sur le campus. Vous verrez la liste des trajets disponibles et pourrez contacter le convoyeur ou faire une demande directe.',
    },
    {
      'icon': Icons.two_wheeler_rounded,
      'title': 'Mode convoyeur',
      'subtitle': 'Proposez un trajet et transportez d’autres étudiants.',
      'response':
          'Passez en mode "Convoyeur", activez votre statut "Disponible" et définissez votre itinéraire. Dès qu\'un étudiant fait une demande sur votre trajet, vous recevez une notification pour accepter la course.',
    },
    {
      'icon': Icons.location_on_outlined,
      'title': 'Localisation',
      'subtitle': 'Facilitez la recherche des trajets.',
      'response':
          'En autorisant la géolocalisation, l\'application calcule automatiquement les meilleures correspondances et permet au convoyé de suivre l\'arrivée du véhicule en temps réel sur la carte.',
    },
    {
      'icon': Icons.notifications_none_rounded,
      'title': 'Notifications',
      'subtitle': 'Suivez vos demandes en direct.',
      'response':
          'Les notifications vous alertent dès qu\'un trajet est confirmé, quand votre convoyeur approche du point de rendez-vous ou si une modification survient sur votre réservation.',
    },
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    final filteredFaq = _faqItems.where((item) {
      final query = _searchQuery.toLowerCase();
      final title = (item['title'] as String).toLowerCase();
      final subtitle = (item['subtitle'] as String).toLowerCase();
      final response = (item['response'] as String).toLowerCase();
      return title.contains(query) ||
          subtitle.contains(query) ||
          response.contains(query);
    }).toList();

    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          Text(
            'Aide',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Recherchez une question ou sélectionnez une catégorie.',
            style: TextStyle(
              fontSize: 14,
              color: colors.onSurface.withOpacity(isDark ? 0.70 : 0.60),
            ),
          ),
          const SizedBox(height: 20),

          // --- Barre de recherche ---
          TextField(
            controller: _searchController,
            onChanged: (value) {
              setState(() {
                _searchQuery = value;
              });
            },
            decoration: InputDecoration(
              hintText: 'Rechercher dans l\'aide...',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        setState(() {
                          _searchQuery = '';
                        });
                      },
                    )
                  : null,
              filled: true,
              fillColor: isDark
                  ? colors.surfaceContainerHigh
                  : colors.surfaceContainerLow,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(15),
                borderSide: BorderSide.none,
              ),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
            ),
          ),
          const SizedBox(height: 20),

          // --- Liste filtrée de questions/réponses ---
          if (filteredFaq.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 30),
              child: Center(
                child: Text(
                  'Aucun résultat trouvé pour "$_searchQuery".',
                  style: TextStyle(
                    color: colors.onSurface.withOpacity(0.6),
                    fontSize: 14,
                  ),
                ),
              ),
            )
          else
            ...filteredFaq.map((item) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: _helpExpandableItem(
                  context,
                  icon: item['icon'] as IconData,
                  title: item['title'] as String,
                  subtitle: item['subtitle'] as String,
                  response: item['response'] as String,
                ),
              );
            }),

          const SizedBox(height: 20),

          // --- Banner d'aide supplémentaire ---
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: isDark
                  ? colors.primaryContainer.withOpacity(0.15)
                  : colors.primary.withOpacity(0.08),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: colors.primary.withOpacity(isDark ? 0.3 : 0.15),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.support_agent_rounded,
                  color: colors.primary,
                  size: 28,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Besoin d’aide supplémentaire ?',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: colors.onSurface,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Contactez-nous depuis la rubrique Commentaires pour nous faire part de votre problème.',
                        style: TextStyle(
                          fontSize: 13,
                          color: colors.onSurface
                              .withOpacity(isDark ? 0.75 : 0.65),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _helpExpandableItem(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    required String response,
  }) {
    final theme = Theme.of(context);
    final colors = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return Container(
      decoration: BoxDecoration(
        color: isDark ? colors.surfaceContainerHigh : theme.cardColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: colors.outline.withOpacity(isDark ? 0.2 : 0.08),
        ),
      ),
      child: Theme(
        data: theme.copyWith(
          dividerColor: Colors.transparent,
        ),
        child: ExpansionTile(
          backgroundColor: Colors.transparent,
          collapsedBackgroundColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          collapsedShape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(15),
          ),
          tilePadding:
              const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          childrenPadding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
          leading: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(isDark ? 0.20 : 0.10),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: colors.primary,
            ),
          ),
          title: Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: colors.onSurface,
            ),
          ),
          subtitle: Text(
            subtitle,
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurface.withOpacity(isDark ? 0.70 : 0.55),
            ),
          ),
          iconColor: colors.primary,
          collapsedIconColor: colors.onSurface.withOpacity(0.40),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: isDark
                      ? colors.onSurface.withOpacity(0.06)
                      : colors.primary.withOpacity(0.04),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  response,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.4,
                    color: colors.onSurface.withOpacity(isDark ? 0.85 : 0.75),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}