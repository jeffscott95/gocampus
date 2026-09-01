import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/user_model.dart';

/// Classe modèle interne pour représenter un élément d'historique
class _HistoriqueItem {
  final String id;
  final String type; // 'trajet' ou 'reservation'
  final String statut;
  final String depart;
  final String destination;
  final DateTime date;
  final String heure;
  final String nom;
  final String photo;
  final String telephone;
  final int nombrePlaces;
  final double montant;

  _HistoriqueItem({
    required this.id,
    required this.type,
    required this.statut,
    required this.depart,
    required this.destination,
    required this.date,
    required this.heure,
    required this.nom,
    required this.photo,
    required this.telephone,
    required this.nombrePlaces,
    required this.montant,
  });
}

class HistoriqueScreen extends StatefulWidget {
  final UserModel user;

  const HistoriqueScreen({
    super.key,
    required this.user,
  });

  @override
  State<HistoriqueScreen> createState() => _HistoriqueScreenState();
}

class _HistoriqueScreenState extends State<HistoriqueScreen> {
  // ============================================================
  // FIRESTORE & FILTRES
  // ============================================================

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String _filtre = 'tous';

  String get _uid => widget.user.uid;

  // ============================================================
  // STREAMS
  // ============================================================

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamTrajets() {
    return _firestore
        .collection('trajets')
        .where('uidConducteur', isEqualTo: _uid)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> _streamReservations() {
    return _firestore
        .collection('reservations')
        .where('convoyeeId', isEqualTo: _uid)
        .snapshots();
  }

  // ============================================================
  // CONVERSEURS ET CONVERTISSEURS DE DONNÉES
  // ============================================================

  DateTime _convertirDate(dynamic rawDate) {
    if (rawDate is Timestamp) {
      return rawDate.toDate();
    } else if (rawDate is String) {
      return DateTime.tryParse(rawDate) ?? DateTime.now();
    } else if (rawDate is DateTime) {
      return rawDate;
    }
    return DateTime.now();
  }

  String _formaterDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/${date.month.toString().padLeft(2, '0')}/${date.year}';
  }

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is double) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0.0;
    return 0.0;
  }

  Color _statutColor(BuildContext context, String statut) {
    switch (statut.toLowerCase()) {
      case 'termine':
      case 'validee':
      case 'confirmee':
        return Colors.green;
      case 'annule':
      case 'rejetee':
        return Colors.red;
      case 'en_attente':
      case 'actif':
      default:
        return Colors.orange;
    }
  }

  String _statutTexte(String statut) {
    switch (statut.toLowerCase()) {
      case 'termine':
      case 'validee':
        return 'Terminé';
      case 'annule':
      case 'rejetee':
        return 'Annulé';
      case 'en_attente':
        return 'En attente';
      case 'actif':
        return 'En cours';
      default:
        return statut.toUpperCase();
    }
  }

  // ============================================================
  // BUILD PRINCIPAL
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 100),
        children: [
          const Text(
            'Historique',
            style: TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Retrouvez toutes vos activités sur GoCampus.',
            style: TextStyle(
              fontSize: 14,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
          const SizedBox(height: 25),

          // Filtres
          Row(
            children: [
              Expanded(
                child: _filterButton(context, title: 'Tous', value: 'tous'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterButton(context, title: 'Terminés', value: 'termine'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _filterButton(context, title: 'Annulés', value: 'annule'),
              ),
            ],
          ),
          const SizedBox(height: 25),

          // Chargement des données combinées
          StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: _streamTrajets(),
            builder: (context, trajetSnapshot) {
              if (trajetSnapshot.connectionState == ConnectionState.waiting) {
                return const Padding(
                  padding: EdgeInsets.all(30),
                  child: Center(child: CircularProgressIndicator()),
                );
              }

              if (trajetSnapshot.hasError) {
                return _errorCard(
                  context,
                  'Impossible de récupérer vos trajets.',
                );
              }

              return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: _streamReservations(),
                builder: (context, reservationSnapshot) {
                  if (reservationSnapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.all(30),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (reservationSnapshot.hasError) {
                    return _errorCard(
                      context,
                      'Impossible de récupérer vos réservations.',
                    );
                  }

                  final List<_HistoriqueItem> activites = [];

                  // Trajets
                  for (final doc in trajetSnapshot.data?.docs ?? []) {
                    final data = doc.data();
                    final item = _HistoriqueItem(
                      id: doc.id,
                      type: 'trajet',
                      statut: data['statut'] ?? 'actif',
                      depart: data['depart'] ?? '',
                      destination: data['destination'] ?? '',
                      date: _convertirDate(data['dateDepart']),
                      heure: data['heureDepart'] ?? '',
                      nom: data['nomConducteur'] ?? widget.user.nom,
                      photo: data['photoConducteur'] ?? '',
                      telephone: data['telephoneConducteur'] ?? '',
                      nombrePlaces: _toInt(data['placesTotales']),
                      montant: _toDouble(data['prix']),
                    );

                    if (_correspondAuFiltre(item)) {
                      activites.add(item);
                    }
                  }

                  // Réservations
                  for (final doc in reservationSnapshot.data?.docs ?? []) {
                    final data = doc.data();
                    final item = _HistoriqueItem(
                      id: doc.id,
                      type: 'reservation',
                      statut: data['statut'] ?? 'en_attente',
                      depart: data['depart'] ?? '',
                      destination: data['destination'] ?? '',
                      date: _convertirDate(data['dateDepart']),
                      heure: data['heureDepart'] ?? '',
                      nom: data['nomConvoyee'] ?? widget.user.nom,
                      photo: '',
                      telephone: '',
                      nombrePlaces: _toInt(data['nombrePlaces']),
                      montant: _toDouble(data['montant']),
                    );

                    if (_correspondAuFiltre(item)) {
                      activites.add(item);
                    }
                  }

                  // Tri antéchronologique (plus récent au plus ancien)
                  activites.sort((a, b) => b.date.compareTo(a.date));

                  if (activites.isEmpty) {
                    return _emptyHistory(context);
                  }

                  return Column(
                    children: activites
                        .map((activite) => _historiqueCard(context, activite))
                        .toList(),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // COMPOSANTS UI
  // ============================================================

  Widget _filterButton(
    BuildContext context, {
    required String title,
    required String value,
  }) {
    final colors = Theme.of(context).colorScheme;
    final bool selected = _filtre == value;

    return GestureDetector(
      onTap: () => setState(() => _filtre = value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: selected ? colors.primary : colors.surface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? colors.primary : colors.onSurface.withOpacity(0.10),
          ),
        ),
        child: Center(
          child: Text(
            title,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w600,
              color: selected ? colors.onPrimary : colors.onSurface.withOpacity(0.65),
            ),
          ),
        ),
      ),
    );
  }

  bool _correspondAuFiltre(_HistoriqueItem item) {
    if (_filtre == 'tous') return true;
    if (_filtre == 'termine') {
      return item.statut == 'termine' || item.statut == 'validee';
    }
    if (_filtre == 'annule') {
      return item.statut == 'annule' || item.statut == 'rejetee';
    }
    return true;
  }

  Widget _historiqueCard(BuildContext context, _HistoriqueItem item) {
    final colors = Theme.of(context).colorScheme;
    final bool trajet = item.type == 'trajet';
    final Color statutColor = _statutColor(context, item.statut);
    final String statutTexte = _statutTexte(item.statut);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(
                      trajet ? Icons.directions_car_rounded : Icons.event_seat_outlined,
                      size: 14,
                      color: colors.primary,
                    ),
                    const SizedBox(width: 5),
                    Text(
                      trajet ? 'CONVOYEUR' : 'CONVOYÉ',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: colors.primary,
                      ),
                    ),
                  ],
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: statutColor.withOpacity(0.10),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  statutTexte,
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: statutColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.my_location_rounded, color: colors.primary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Départ',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurface.withOpacity(0.50),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.depart,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.location_on_rounded, color: colors.tertiary, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Destination',
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.onSurface.withOpacity(0.50),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      item.destination,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _info(
                  context,
                  Icons.calendar_today_outlined,
                  _formaterDate(item.date),
                ),
              ),
              Expanded(
                child: _info(
                  context,
                  Icons.access_time_outlined,
                  item.heure,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _info(
                  context,
                  Icons.event_seat_outlined,
                  '${item.nombrePlaces} place(s)',
                ),
              ),
              if (item.montant > 0)
                Expanded(
                  child: _info(
                    context,
                    Icons.payments_outlined,
                    '${item.montant.toStringAsFixed(0)} FCFA',
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Row(
              children: [
                Icon(
                  trajet ? Icons.route_outlined : Icons.history_rounded,
                  size: 17,
                  color: colors.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    trajet
                        ? 'Vous avez proposé ce trajet.'
                        : 'Vous avez effectué une réservation.',
                    style: TextStyle(
                      fontSize: 11,
                      color: colors.onSurface.withOpacity(0.60),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _info(BuildContext context, IconData icon, String texte) {
    final colors = Theme.of(context).colorScheme;
    return Row(
      children: [
        Icon(icon, size: 15, color: colors.onSurface.withOpacity(0.55)),
        const SizedBox(width: 5),
        Expanded(
          child: Text(
            texte,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurface.withOpacity(0.65),
            ),
          ),
        ),
      ],
    );
  }

  Widget _emptyHistory(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    String titre;
    String description;

    if (_filtre == 'termine') {
      titre = 'Aucun trajet terminé';
      description = 'Vos activités terminées apparaîtront ici.';
    } else if (_filtre == 'annule') {
      titre = 'Aucune activité annulée';
      description = 'Vos trajets annulés ou réservations rejetées apparaîtront ici.';
    } else {
      titre = 'Aucune activité';
      description = 'Votre historique apparaîtra ici après vos premières activités.';
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 45),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.onSurface.withOpacity(0.08)),
      ),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.10),
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.history_rounded,
              size: 35,
              color: colors.primary,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            titre,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            description,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _errorCard(BuildContext context, String message) {
    final colors = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: Colors.red.withOpacity(0.15)),
      ),
      child: Column(
        children: [
          const Icon(
            Icons.error_outline,
            color: Colors.red,
            size: 40,
          ),
          const SizedBox(height: 12),
          const Text(
            'Erreur',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }
}