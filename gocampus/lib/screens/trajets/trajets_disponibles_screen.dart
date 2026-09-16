import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';

import '../../models/trajet_model.dart';
import '../../services/trajet_service.dart';
import '../../utils/photo_helper.dart';
import 'reservation_screen.dart';

class TrajetsDisponiblesScreen extends StatefulWidget {
  const TrajetsDisponiblesScreen({
    super.key,
  });

  @override
  State<TrajetsDisponiblesScreen> createState() =>
      _TrajetsDisponiblesScreenState();
}

class _TrajetsDisponiblesScreenState
    extends State<TrajetsDisponiblesScreen> {
  final TrajetService _trajetService = TrajetService();
  final TextEditingController _searchController = TextEditingController();
  String _searchQuery = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Trajets disponibles',
        ),
      ),

      body: Column(
        children: [
          // ======================================================
          // BARRE DE RECHERCHE
          // ======================================================
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: TextField(
              controller: _searchController,
              onChanged: (value) {
                setState(() {
                  _searchQuery = value;
                });
              },
              decoration: InputDecoration(
                hintText: 'Rechercher par lieu ou conducteur...',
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
                fillColor: colors.surfaceContainerLow,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 12,
                ),
              ),
            ),
          ),

          // ======================================================
          // STREAM BUILDER
          // ======================================================
          Expanded(
            child: StreamBuilder<List<TrajetModel>>(
              stream: _trajetService.getTrajetsActifs(),
              builder: (context, snapshot) {
                // CHARGEMENT
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(),
                  );
                }

                // ERREUR
                if (snapshot.hasError) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.error_outline,
                            size: 60,
                            color: colors.error,
                          ),
                          const SizedBox(height: 15),
                          const Text(
                            'Impossible de charger les trajets.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${snapshot.error}',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                final tousLesTrajets = snapshot.data ?? [];

                // FIX: on exclut le trajet du convoyeur connecté,
                // comme le fait déjà TrajetService.rechercherTrajets().
                // Avant, un convoyeur pouvait voir son propre trajet
                // ici avec un bouton "RÉSERVER" actif, qui échouait
                // silencieusement (message d'erreur) au clic.
                final String? currentUid =
                    FirebaseAuth.instance.currentUser?.uid;

                final trajetsSansLesSiens = currentUid == null
                    ? tousLesTrajets
                    : tousLesTrajets
                        .where(
                          (trajet) =>
                              trajet.uidConducteur != currentUid,
                        )
                        .toList();

                // FILTRAGE DYNAMIQUE
                final trajets = trajetsSansLesSiens.where((trajet) {
                  final query = _searchQuery.toLowerCase().trim();
                  if (query.isEmpty) return true;

                  final depart = trajet.depart.toLowerCase();
                  final destination = trajet.destination.toLowerCase();
                  final conducteur = trajet.nomConducteur.toLowerCase();

                  return depart.contains(query) ||
                      destination.contains(query) ||
                      conducteur.contains(query);
                }).toList();

                // AUCUN TRAJET APPRÈS FILTRAGE OU INITALEMENT
                if (trajets.isEmpty) {
                  return _aucunTrajet(
                    context,
                    isFiltered: _searchQuery.isNotEmpty,
                  );
                }

                // LISTE DES TRAJETS
                return ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
                  itemCount: trajets.length,
                  itemBuilder: (context, index) {
                    final trajet = trajets[index];
                    return _trajetCard(
                      context,
                      trajet,
                      key: ValueKey(trajet.id),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARTE TRAJET
  // ============================================================

  Widget _trajetCard(
    BuildContext context,
    TrajetModel trajet, {
    Key? key,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      key: key,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: colors.onSurface.withOpacity(0.08),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // CONDUCTEUR
          Row(
            children: [
              Builder(
                builder: (context) {
                  final ImageProvider? photoProvider =
                      buildPhotoProvider(trajet.photoConducteur);

                  return CircleAvatar(
                    radius: 22,
                    backgroundImage: photoProvider,
                    child: photoProvider == null
                        ? const Icon(Icons.person)
                        : null,
                  );
                },
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      trajet.nomConducteur.isEmpty
                          ? 'Conducteur'
                          : trajet.nomConducteur,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      trajet.modeDeplacement == 'moto'
                          ? '🏍️ Moto'
                          : trajet.modeDeplacement == 'autre'
                              ? '🚌 Autre'
                              : '🚗 Voiture',
                      style: TextStyle(
                        fontSize: 12,
                        color: colors.onSurface.withOpacity(0.55),
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                '${trajet.prix.toStringAsFixed(0)} F',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),

          // DÉPART
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.my_location,
                color: colors.primary,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  trajet.depart,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // DESTINATION
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                Icons.location_on,
                color: colors.tertiary,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  trajet.destination,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 10),

          // DATE / HEURE / PLACES
          Row(
            children: [
              Expanded(
                child: _information(
                  context,
                  Icons.calendar_today,
                  '${trajet.dateDepart.day.toString().padLeft(2, '0')}/'
                  '${trajet.dateDepart.month.toString().padLeft(2, '0')}/'
                  '${trajet.dateDepart.year}',
                ),
              ),
              Expanded(
                child: _information(
                  context,
                  Icons.access_time,
                  trajet.heureDepart,
                ),
              ),
              Expanded(
                child: _information(
                  context,
                  Icons.event_seat,
                  '${trajet.placesDisponibles} place(s)',
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          // VÉHICULE
          if (trajet.descriptionVehicule.isNotEmpty)
            Text(
              trajet.descriptionVehicule,
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurface.withOpacity(0.65),
              ),
            ),
          if (trajet.couleurVehicule.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                'Couleur : ${trajet.couleurVehicule}',
                style: TextStyle(
                  fontSize: 12,
                  color: colors.onSurface.withOpacity(0.55),
                ),
              ),
            ),
          const SizedBox(height: 18),

          // BOUTON RÉSERVER
          SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton.icon(
              onPressed: trajet.placesDisponibles > 0
                  ? () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ReservationScreen(
                            trajet: trajet,
                          ),
                        ),
                      );
                    }
                  : null,
              icon: const Icon(Icons.event_seat),
              label: Text(
                trajet.placesDisponibles > 0 ? 'RÉSERVER' : 'COMPLET',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // INFORMATIONS
  // ============================================================

  Widget _information(
    BuildContext context,
    IconData icon,
    String texte,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 18,
          color: colors.primary,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texte,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // AUCUN TRAJET
  // ============================================================

  Widget _aucunTrajet(
    BuildContext context, {
    bool isFiltered = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(30),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              isFiltered ? Icons.search_off_rounded : Icons.route_outlined,
              size: 70,
              color: colors.primary.withOpacity(0.60),
            ),
            const SizedBox(height: 20),
            Text(
              isFiltered ? 'Aucun résultat' : 'Aucun trajet disponible',
              style: const TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              isFiltered
                  ? 'Aucun trajet ne correspond à "$_searchQuery".'
                  : 'Les convoyeurs n’ont pas encore publié de trajet actif.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                color: colors.onSurface.withOpacity(0.55),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
