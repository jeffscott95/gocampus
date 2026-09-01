
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/historique_model.dart';

class HistoriqueService {
  // ============================================================
  // FIREBASE
  // ============================================================

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ============================================================
  // COLLECTION HISTORIQUE
  // ============================================================

  CollectionReference<Map<String, dynamic>>
      get _historiqueCollection =>
          _firestore.collection('historique');

  // ============================================================
  // AJOUTER UNE ACTIVITÉ
  // ============================================================

  Future<String> ajouterActivite({
    required String type,
    required String titre,
    required String description,

    String trajetId = '',
    String reservationId = '',

    String mode = '',
    String statut = 'success',

    DateTime? date,
  }) async {
    final User? user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    // ==========================================================
    // CRÉER LE DOCUMENT
    // ==========================================================

    final document =
        _historiqueCollection.doc();

    // ==========================================================
    // CRÉER LE MODÈLE
    // ==========================================================

    final historique = HistoriqueModel(
      id: document.id,

      uid: user.uid,

      type: type,

      titre: titre,

      description: description,

      trajetId: trajetId,

      reservationId: reservationId,

      mode: mode,

      statut: statut,

      date: date ?? DateTime.now(),
    );

    // ==========================================================
    // ENREGISTRER
    // ==========================================================

    await document.set(
      historique.toMap(),
    );

    return document.id;
  }

  // ============================================================
  // RÉCUPÉRER MON HISTORIQUE
  // ============================================================

  Stream<List<HistoriqueModel>>
      getMonHistorique() {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _historiqueCollection
        .where(
          'uid',
          isEqualTo: user.uid,
        )
        .snapshots()
        .map(
          (snapshot) {
            final historique =
                snapshot.docs.map(
              (doc) {
                return HistoriqueModel.fromMap(
                  doc.id,
                  doc.data(),
                );
              },
            ).toList();

            // ==================================================
            // TRIER DU PLUS RÉCENT AU PLUS ANCIEN
            // ==================================================

            historique.sort(
              (a, b) =>
                  b.date.compareTo(a.date),
            );

            return historique;
          },
        );
  }

  // ============================================================
  // RÉCUPÉRER UNE ACTIVITÉ
  // ============================================================

  Future<HistoriqueModel?>
      getActivite(
    String historiqueId,
  ) async {
    final document =
        await _historiqueCollection
            .doc(historiqueId)
            .get();

    if (!document.exists) {
      return null;
    }

    final data =
        document.data();

    if (data == null) {
      return null;
    }

    return HistoriqueModel.fromMap(
      document.id,
      data,
    );
  }

  // ============================================================
  // SUPPRIMER UNE ACTIVITÉ
  // ============================================================

  Future<void> supprimerActivite(
    String historiqueId,
  ) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final document =
        await _historiqueCollection
            .doc(historiqueId)
            .get();

    if (!document.exists) {
      throw Exception(
        'Activité introuvable.',
      );
    }

    final data =
        document.data();

    if (data == null) {
      throw Exception(
        'Données de l’activité introuvables.',
      );
    }

    // ==========================================================
    // VÉRIFIER LE PROPRIÉTAIRE
    // ==========================================================

    if (data['uid'] != user.uid) {
      throw Exception(
        'Vous ne pouvez pas supprimer cette activité.',
      );
    }

    await _historiqueCollection
        .doc(historiqueId)
        .delete();
  }

  // ============================================================
  // SUPPRIMER TOUT MON HISTORIQUE
  // ============================================================

  Future<void>
      supprimerToutMonHistorique() async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final snapshot =
        await _historiqueCollection
            .where(
              'uid',
              isEqualTo: user.uid,
            )
            .get();

    // ==========================================================
    // BATCH FIRESTORE
    // ==========================================================

    final batch =
        _firestore.batch();

    for (final document
        in snapshot.docs) {
      batch.delete(document.reference);
    }

    await batch.commit();
  }

  // ============================================================
  // ACTIVITÉS LIÉES À UN TRAJET
  // ============================================================

  Stream<List<HistoriqueModel>>
      getHistoriqueTrajet(
    String trajetId,
  ) {
    return _historiqueCollection
        .where(
          'trajetId',
          isEqualTo: trajetId,
        )
        .snapshots()
        .map(
          (snapshot) {
            final historique =
                snapshot.docs.map(
              (doc) {
                return HistoriqueModel.fromMap(
                  doc.id,
                  doc.data(),
                );
              },
            ).toList();

            historique.sort(
              (a, b) =>
                  b.date.compareTo(a.date),
            );

            return historique;
          },
        );
  }

  // ============================================================
  // ACTIVITÉS LIÉES À UNE RÉSERVATION
  // ============================================================

  Stream<List<HistoriqueModel>>
      getHistoriqueReservation(
    String reservationId,
  ) {
    return _historiqueCollection
        .where(
          'reservationId',
          isEqualTo: reservationId,
        )
        .snapshots()
        .map(
          (snapshot) {
            final historique =
                snapshot.docs.map(
              (doc) {
                return HistoriqueModel.fromMap(
                  doc.id,
                  doc.data(),
                );
              },
            ).toList();

            historique.sort(
              (a, b) =>
                  b.date.compareTo(a.date),
            );

            return historique;
          },
        );
  }

  // ============================================================
  // RACCOURCIS POUR LES ACTIVITÉS
  // ============================================================

  Future<String>
      enregistrerTrajetPublie({
    required String trajetId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'trajet_publie',
      titre: 'Trajet publié',
      description:
          'Vous avez publié le trajet '
          '$depart → $destination.',
      trajetId: trajetId,
      mode: 'convoyeur',
      statut: 'success',
    );
  }

  // ============================================================

  Future<String>
      enregistrerReservationDemandee({
    required String trajetId,
    required String reservationId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'reservation_demandee',
      titre: 'Demande de réservation',
      description:
          'Vous avez demandé une place pour le trajet '
          '$depart → $destination.',
      trajetId: trajetId,
      reservationId: reservationId,
      mode: 'convoyé',
      statut: 'pending',
    );
  }

  // ============================================================

  Future<String>
      enregistrerReservationValidee({
    required String trajetId,
    required String reservationId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'reservation_validee',
      titre: 'Réservation confirmée',
      description:
          'Votre réservation pour le trajet '
          '$depart → $destination a été confirmée.',
      trajetId: trajetId,
      reservationId: reservationId,
      mode: 'convoyé',
      statut: 'success',
    );
  }

  // ============================================================

  Future<String>
      enregistrerReservationRejetee({
    required String trajetId,
    required String reservationId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'reservation_rejetee',
      titre: 'Réservation refusée',
      description:
          'Votre demande pour le trajet '
          '$depart → $destination a été refusée.',
      trajetId: trajetId,
      reservationId: reservationId,
      mode: 'convoyé',
      statut: 'error',
    );
  }

  // ============================================================

  Future<String>
      enregistrerReservationAnnulee({
    required String trajetId,
    required String reservationId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'reservation_annulee',
      titre: 'Réservation annulée',
      description:
          'Vous avez retiré votre demande pour le trajet '
          '$depart → $destination.',
      trajetId: trajetId,
      reservationId: reservationId,
      mode: 'convoyé',
      statut: 'warning',
    );
  }

  // ============================================================

  Future<String>
      enregistrerTrajetAnnule({
    required String trajetId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'trajet_annule',
      titre: 'Trajet annulé',
      description:
          'Le trajet $depart → $destination a été annulé.',
      trajetId: trajetId,
      mode: 'convoyeur',
      statut: 'error',
    );
  }

  // ============================================================

  Future<String>
      enregistrerTrajetTermine({
    required String trajetId,
    required String depart,
    required String destination,
  }) {
    return ajouterActivite(
      type: 'trajet_termine',
      titre: 'Trajet terminé',
      description:
          'Le trajet $depart → $destination est terminé.',
      trajetId: trajetId,
      mode: 'convoyeur',
      statut: 'success',
    );
  }
}

