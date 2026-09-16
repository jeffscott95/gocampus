import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/notification_model.dart';

class NotificationService {
  // ============================================================
  // FIREBASE
  // ============================================================

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ============================================================
  // COLLECTION FIRESTORE
  // ============================================================

  CollectionReference<Map<String, dynamic>>
      get _notificationsCollection =>
          _firestore.collection('notifications');

  // ============================================================
  // UTILISATEUR CONNECTÉ
  // ============================================================

  User? get currentUser => _auth.currentUser;

  String? get currentUserId =>
      _auth.currentUser?.uid;

  // ============================================================
  // CRÉER UNE NOTIFICATION
  // ============================================================

  Future<String> creerNotification({
    required String userId,
    required String titre,
    required String message,
    required String type,
    String? trajetId,
    String? reservationId,
  }) async {
    if (userId.trim().isEmpty) {
      throw Exception(
        'L’identifiant du destinataire est vide.',
      );
    }

    if (titre.trim().isEmpty) {
      throw Exception(
        'Le titre de la notification est vide.',
      );
    }

    if (message.trim().isEmpty) {
      throw Exception(
        'Le message de la notification est vide.',
      );
    }

    if (type.trim().isEmpty) {
      throw Exception(
        'Le type de notification est vide.',
      );
    }

    final DocumentReference<Map<String, dynamic>>
        notificationRef =
        _notificationsCollection.doc();

    final NotificationModel notification =
        NotificationModel(
      id: notificationRef.id,
      userId: userId.trim(),
      titre: titre.trim(),
      message: message.trim(),
      type: type.trim(),
      trajetId: trajetId,
      reservationId: reservationId,
      lue: false,
      dateCreation: DateTime.now(),
    );

    await notificationRef.set(
      notification.toMap(),
    );

    return notificationRef.id;
  }

  // ============================================================
  // RÉCUPÉRER MES NOTIFICATIONS
  // ============================================================

  Stream<List<NotificationModel>>
      getMesNotifications() {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _notificationsCollection
        .where(
          'userId',
          isEqualTo: user.uid,
        )
        .snapshots()
        .map(
      (snapshot) {
        final List<NotificationModel>
            notifications =
            snapshot.docs
                .map(
          (doc) {
            return NotificationModel.fromMap(
              doc.id,
              doc.data(),
            );
          },
        ).toList();

        // Les plus récentes en premier
        notifications.sort(
          (a, b) =>
              b.dateCreation.compareTo(
            a.dateCreation,
          ),
        );

        return notifications;
      },
    );
  }

  // ============================================================
  // RÉCUPÉRER LES NOTIFICATIONS NON LUES
  // ============================================================

  Stream<List<NotificationModel>>
      getNotificationsNonLues() {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _notificationsCollection
        .where(
          'userId',
          isEqualTo: user.uid,
        )
        .where(
          'lue',
          isEqualTo: false,
        )
        .snapshots()
        .map(
      (snapshot) {
        final List<NotificationModel>
            notifications =
            snapshot.docs
                .map(
          (doc) {
            return NotificationModel.fromMap(
              doc.id,
              doc.data(),
            );
          },
        ).toList();

        notifications.sort(
          (a, b) =>
              b.dateCreation.compareTo(
            a.dateCreation,
          ),
        );

        return notifications;
      },
    );
  }

  // ============================================================
  // COMPTER LES NOTIFICATIONS NON LUES
  // ============================================================

  Stream<int>
      getNombreNotificationsNonLues() {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      return Stream.value(0);
    }

    return _notificationsCollection
        .where(
          'userId',
          isEqualTo: user.uid,
        )
        .where(
          'lue',
          isEqualTo: false,
        )
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs.length;
      },
    );
  }

  // ============================================================
  // NOUVEAU : ÉCOUTER LES NOTIFICATIONS QUI ARRIVENT EN DIRECT
  // ============================================================
  //
  // Contrairement à getMesNotifications()/getNombreNotifications...
  // qui renvoient TOUT à chaque changement, cette méthode ne
  // déclenche onNouvelle() QUE pour les documents qui viennent
  // d'être créés APRÈS le début de l'écoute — jamais pour ceux qui
  // existaient déjà (sinon un popup système s'afficherait pour de
  // vieilles notifications à chaque redémarrage de l'app).
  //
  // Retourne un StreamSubscription à conserver et annuler
  // (.cancel()) dans le dispose() de l'appelant.

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>
      ecouterNouvellesNotifications({
    required void Function(String titre, String message) onNouvelle,
  }) {
    final User? user = _auth.currentUser;

    bool premierSnapshotTraite = false;

    return _notificationsCollection
        .where(
          'userId',
          isEqualTo: user?.uid ?? '__aucun_utilisateur__',
        )
        .snapshots()
        .listen((snapshot) {
      if (!premierSnapshotTraite) {
        // On ignore le tout premier batch : ce sont les
        // notifications déjà existantes, pas des nouvelles.
        premierSnapshotTraite = true;
        return;
      }

      for (final change in snapshot.docChanges) {
        if (change.type == DocumentChangeType.added) {
          final Map<String, dynamic>? data = change.doc.data();

          if (data != null) {
            onNouvelle(
              (data['titre'] ?? 'Notification').toString(),
              (data['message'] ?? '').toString(),
            );
          }
        }
      }
    });
  }

  // ============================================================
  // MARQUER UNE NOTIFICATION COMME LUE
  // ============================================================

  Future<void> marquerCommeLue(
    String notificationId,
  ) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    if (notificationId.trim().isEmpty) {
      throw Exception(
        'Identifiant de notification invalide.',
      );
    }

    final DocumentReference<Map<String, dynamic>>
        notificationRef =
        _notificationsCollection.doc(
      notificationId,
    );

    final DocumentSnapshot<Map<String, dynamic>>
        document =
        await notificationRef.get();

    if (!document.exists) {
      throw Exception(
        'Notification introuvable.',
      );
    }

    final Map<String, dynamic>? data =
        document.data();

    if (data == null) {
      throw Exception(
        'Données de notification introuvables.',
      );
    }

    if (data['userId']?.toString() !=
        user.uid) {
      throw Exception(
        'Vous ne pouvez pas modifier cette notification.',
      );
    }

    await notificationRef.update({
      'lue': true,
    });
  }

  // ============================================================
  // MARQUER TOUTES LES NOTIFICATIONS COMME LUES
  // ============================================================

  Future<void> marquerToutesCommeLues() async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final QuerySnapshot<Map<String, dynamic>>
        snapshot =
        await _notificationsCollection
            .where(
              'userId',
              isEqualTo: user.uid,
            )
            .where(
              'lue',
              isEqualTo: false,
            )
            .get();

    if (snapshot.docs.isEmpty) {
      return;
    }

    final WriteBatch batch =
        _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.update(
        doc.reference,
        {
          'lue': true,
        },
      );
    }

    await batch.commit();
  }

  // ============================================================
  // SUPPRIMER UNE NOTIFICATION
  // ============================================================

  Future<void> supprimerNotification(
    String notificationId,
  ) async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    if (notificationId.trim().isEmpty) {
      throw Exception(
        'Identifiant de notification invalide.',
      );
    }

    final DocumentReference<Map<String, dynamic>>
        notificationRef =
        _notificationsCollection.doc(
      notificationId,
    );

    final DocumentSnapshot<Map<String, dynamic>>
        document =
        await notificationRef.get();

    if (!document.exists) {
      throw Exception(
        'Notification introuvable.',
      );
    }

    final Map<String, dynamic>? data =
        document.data();

    if (data == null) {
      throw Exception(
        'Données de notification introuvables.',
      );
    }

    if (data['userId']?.toString() !=
        user.uid) {
      throw Exception(
        'Vous ne pouvez pas supprimer cette notification.',
      );
    }

    await notificationRef.delete();
  }

  // ============================================================
  // SUPPRIMER TOUTES MES NOTIFICATIONS
  // ============================================================

  Future<void>
      supprimerToutesMesNotifications() async {
    final User? user =
        _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final QuerySnapshot<Map<String, dynamic>>
        snapshot =
        await _notificationsCollection
            .where(
              'userId',
              isEqualTo: user.uid,
            )
            .get();

    if (snapshot.docs.isEmpty) {
      return;
    }

    final WriteBatch batch =
        _firestore.batch();

    for (final doc in snapshot.docs) {
      batch.delete(
        doc.reference,
      );
    }

    await batch.commit();
  }

  // ============================================================
  // NOUVELLE DEMANDE DE RÉSERVATION
  // ============================================================

  Future<void> notifierNouvelleReservation({
    required String convoyeurId,
    required String nomConvoyee,
    required String trajetId,
    required String reservationId,
    required int nombrePlaces,
  }) async {
    await creerNotification(
      userId: convoyeurId,
      titre: 'Nouvelle demande de réservation',
      message:
          '$nomConvoyee souhaite réserver '
          '$nombrePlaces '
          '${nombrePlaces > 1 ? 'places' : 'place'} '
          'pour votre trajet.',
      type: 'reservation',
      trajetId: trajetId,
      reservationId: reservationId,
    );
  }

  // ============================================================
  // RÉSERVATION VALIDÉE
  // ============================================================

  Future<void> notifierReservationValidee({
    required String convoyeeId,
    required String trajetId,
    required String reservationId,
  }) async {
    await creerNotification(
      userId: convoyeeId,
      titre: 'Réservation acceptée',
      message:
          'Votre demande de réservation '
          'a été acceptée par le convoyeur.',
      type: 'reservation_validee',
      trajetId: trajetId,
      reservationId: reservationId,
    );
  }

  // ============================================================
  // RÉSERVATION REJETÉE
  // ============================================================

  Future<void> notifierReservationRejetee({
    required String convoyeeId,
    required String trajetId,
    required String reservationId,
  }) async {
    await creerNotification(
      userId: convoyeeId,
      titre: 'Réservation rejetée',
      message:
          'Votre demande de réservation '
          'a été rejetée par le convoyeur.',
      type: 'reservation_rejetee',
      trajetId: trajetId,
      reservationId: reservationId,
    );
  }

  // ============================================================
  // RÉSERVATION ANNULÉE
  // ============================================================

  Future<void> notifierReservationAnnulee({
    required String convoyeurId,
    required String nomConvoyee,
    required String trajetId,
    required String reservationId,
  }) async {
    await creerNotification(
      userId: convoyeurId,
      titre: 'Réservation annulée',
      message:
          '$nomConvoyee a annulé sa réservation.',
      type: 'reservation_annulee',
      trajetId: trajetId,
      reservationId: reservationId,
    );
  }

  // ============================================================
  // TRAJET TERMINÉ
  // ============================================================

  Future<void> notifierTrajetTermine({
    required String convoyeeId,
    required String trajetId,
  }) async {
    await creerNotification(
      userId: convoyeeId,
      titre: 'Trajet terminé',
      message:
          'Le trajet est arrivé à destination.',
      type: 'trajet_termine',
      trajetId: trajetId,
    );
  }

  // ============================================================
  // TRAJET ANNULÉ
  // ============================================================

  Future<void> notifierTrajetAnnule({
    required String convoyeeId,
    required String trajetId,
  }) async {
    await creerNotification(
      userId: convoyeeId,
      titre: 'Trajet annulé',
      message:
          'Le convoyeur a annulé le trajet.',
      type: 'trajet_annule',
      trajetId: trajetId,
    );
  }

  // ============================================================
  // NOTIFICATION SYSTÈME
  // ============================================================

  Future<void> notifierSysteme({
    required String userId,
    required String titre,
    required String message,
  }) async {
    await creerNotification(
      userId: userId,
      titre: titre,
      message: message,
      type: 'systeme',
    );
  }

  // ============================================================
  // NOTIFICATION INFORMATION
  // ============================================================

  Future<void> notifierInformation({
    required String userId,
    required String titre,
    required String message,
  }) async {
    await creerNotification(
      userId: userId,
      titre: titre,
      message: message,
      type: 'information',
    );
  }
}