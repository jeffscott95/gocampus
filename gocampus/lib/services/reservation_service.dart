import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/reservation_model.dart';
import 'notification_service.dart';

class ReservationService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // NOUVEAU : pour déclencher les notifications aux bons moments.
  final NotificationService _notificationService =
      NotificationService();

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ============================================================
  // COLLECTIONS
  // ============================================================

  CollectionReference<Map<String, dynamic>>
      get _reservationsCollection =>
          _firestore.collection('reservations');

  CollectionReference<Map<String, dynamic>>
      get _trajetsCollection =>
          _firestore.collection('trajets');

  CollectionReference<Map<String, dynamic>>
      get _usersCollection =>
          _firestore.collection('users');

  // ============================================================
  // UTILISATEUR CONNECTÉ
  // ============================================================

  User? get _currentUser => _auth.currentUser;

  // ============================================================
  // CONVERSION DATE
  // ============================================================

  DateTime? _convertirDate(dynamic value) {
    if (value == null) {
      return null;
    }

    // Firestore Timestamp
    if (value is Timestamp) {
      return value.toDate();
    }

    // DateTime
    if (value is DateTime) {
      return value;
    }

    // String
    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  // ============================================================
  // DATE + HEURE DU TRAJET
  // ============================================================

  DateTime? _dateHeureDepart(
    Map<String, dynamic> data,
  ) {
    final DateTime? date =
        _convertirDate(data['dateDepart']);

    if (date == null) {
      return null;
    }

    final String heure =
        (data['heureDepart'] ?? '')
            .toString()
            .trim();

    // Si aucune heure n'est enregistrée,
    // on utilise uniquement la date.
    if (heure.isEmpty) {
      return DateTime(
        date.year,
        date.month,
        date.day,
      );
    }

    int heureMinute = 0;
    int minute = 0;

    final List<String> morceaux =
        heure.split(':');

    if (morceaux.isNotEmpty) {
      heureMinute =
          int.tryParse(morceaux[0]) ?? 0;
    }

    if (morceaux.length > 1) {
      minute =
          int.tryParse(morceaux[1]) ?? 0;
    }

    return DateTime(
      date.year,
      date.month,
      date.day,
      heureMinute,
      minute,
    );
  }

  // ============================================================
  // TRAJET TERMINÉ
  // ============================================================

  // NOUVEAU : même règle que dans TrajetService — un trajet
  // expire aussi 24h après sa publication, même si son heure de
  // départ n'est pas encore passée.
  static const Duration _dureeVieMax = Duration(hours: 24);

  bool _trajetEstTermine(
    Map<String, dynamic> data,
  ) {
    final String statut =
        (data['statut'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

    // Statuts explicitement terminés
    if (statut == 'termine' ||
        statut == 'terminé' ||
        statut == 'annule' ||
        statut == 'annulé') {
      return true;
    }

    final DateTime? creation =
        _convertirDate(data['dateCreation']);

    if (creation != null &&
        DateTime.now().isAfter(
          creation.add(_dureeVieMax),
        )) {
      return true;
    }

    final DateTime? depart =
        _dateHeureDepart(data);

    // Impossible de déterminer la date
    if (depart == null) {
      return false;
    }

    // Le trajet est considéré comme expiré
    // lorsque sa date/heure de départ est passée.
    return !DateTime.now().isBefore(depart);
  }

  // ============================================================
  // RÉSERVER UN TRAJET
  // ============================================================

  Future<String> reserverTrajet({
    required String trajetId,
    required int nombrePlaces,
  }) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    if (trajetId.trim().isEmpty) {
      throw Exception(
        'Identifiant du trajet invalide.',
      );
    }

    if (nombrePlaces <= 0) {
      throw Exception(
        'Le nombre de places doit être supérieur à 0.',
      );
    }

    // ==========================================================
    // RÉCUPÉRER LE TRAJET
    // ==========================================================

    final DocumentReference<Map<String, dynamic>>
        trajetRef =
        _trajetsCollection.doc(trajetId);

    final DocumentSnapshot<Map<String, dynamic>>
        trajetSnapshot =
        await trajetRef.get();

    if (!trajetSnapshot.exists) {
      throw Exception(
        'Trajet introuvable.',
      );
    }

    final Map<String, dynamic>? trajetData =
        trajetSnapshot.data();

    if (trajetData == null) {
      throw Exception(
        'Données du trajet introuvables.',
      );
    }

    // ==========================================================
    // VÉRIFIER LA DATE DU TRAJET
    // ==========================================================

    if (_trajetEstTermine(trajetData)) {
      throw Exception(
        'Ce trajet est déjà terminé ou son heure de départ est passée.',
      );
    }

    // ==========================================================
    // VÉRIFIER LE STATUT
    // ==========================================================

    final String statutTrajet =
        (trajetData['statut'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

    if (statutTrajet != 'actif') {
      throw Exception(
        'Ce trajet n’est plus disponible.',
      );
    }

    // ==========================================================
    // VÉRIFIER LES PLACES
    // ==========================================================

    final int placesDisponibles =
        _toInt(
      trajetData['placesDisponibles'],
    );

    if (placesDisponibles <= 0) {
      throw Exception(
        'Il n’y a plus de place disponible.',
      );
    }

    if (nombrePlaces > placesDisponibles) {
      throw Exception(
        'Il ne reste que $placesDisponibles place(s) disponible(s).',
      );
    }

    // ==========================================================
    // EMPÊCHER DE RÉSERVER SON PROPRE TRAJET
    // ==========================================================

    final String uidConducteur =
        (trajetData['uidConducteur'] ??
                '')
            .toString();

    if (uidConducteur.isEmpty) {
      throw Exception(
        'Le conducteur de ce trajet est introuvable.',
      );
    }

    if (uidConducteur == user.uid) {
      throw Exception(
        'Vous ne pouvez pas réserver votre propre trajet.',
      );
    }

    // ==========================================================
    // VÉRIFIER LES ANCIENNES RÉSERVATIONS
    // ==========================================================

    final QuerySnapshot<
            Map<String, dynamic>>
        anciennes =
        await _reservationsCollection
            .where(
              'trajetId',
              isEqualTo: trajetId,
            )
            .where(
              'convoyeeId',
              isEqualTo: user.uid,
            )
            .get();

    for (final QueryDocumentSnapshot<
            Map<String, dynamic>>
        doc in anciennes.docs) {
      final Map<String, dynamic> data =
          doc.data();

      final String statut =
          (data['statut'] ?? '')
              .toString()
              .toLowerCase()
              .trim();

      if (statut == 'en_attente' ||
          statut == 'acceptee') {
        throw Exception(
          'Vous avez déjà demandé ce trajet.',
        );
      }
    }

    // ==========================================================
    // RÉCUPÉRER LE PROFIL DU CONVOYÉ
    // ==========================================================

    final DocumentSnapshot<
            Map<String, dynamic>>
        userSnapshot =
        await _usersCollection
            .doc(user.uid)
            .get();

    final Map<String, dynamic> userData =
        userSnapshot.data() ?? {};

    // ==========================================================
    // CALCUL DU MONTANT
    // ==========================================================

    final double prix =
        _toDouble(
      trajetData['prix'],
    );

    final double montant =
        prix * nombrePlaces;

    // ==========================================================
    // CRÉER LA RÉSERVATION
    // ==========================================================

    final DocumentReference<
            Map<String, dynamic>>
        reservationRef =
        _reservationsCollection.doc();

    final Map<String, dynamic> data = {
      'id': reservationRef.id,

      // Convoyé
      'convoyeeId': user.uid,

      // Convoyeur
      'convoyeurId': uidConducteur,

      // Compatibilité anciennes données
      'uidConvoye': user.uid,
      'uidConducteur': uidConducteur,

      // Trajet
      'trajetId': trajetId,

      // Informations convoyé
      'nomConvoyee':
          (userData['nom'] ?? '').toString(),

      'telephoneConvoyee':
          (userData['telephone'] ??
                  userData['numero'] ??
                  '')
              .toString(),

      'photoConvoyee':
          (userData['photoUrl'] ?? '')
              .toString(),

      // Informations trajet
      'depart':
          (trajetData['depart'] ?? '')
              .toString(),

      'destination':
          (trajetData['destination'] ?? '')
              .toString(),

      // On conserve directement la valeur
      // Firestore de dateDepart.
      'dateDepart':
          trajetData['dateDepart'],

      'heureDepart':
          (trajetData['heureDepart'] ?? '')
              .toString(),

      // Réservation
      'nombrePlaces': nombrePlaces,

      'montant': montant,

      'statut': 'en_attente',

      'dateCreation':
          FieldValue.serverTimestamp(),
    };

    await reservationRef.set(data);

    // NOUVEAU : notifier le convoyeur qu'une nouvelle demande
    // vient d'arriver. Non bloquant : si ça échoue, la réservation
    // reste valide, on ne pénalise pas l'utilisateur pour un
    // problème de notification.
    try {
      await _notificationService.notifierNouvelleReservation(
        convoyeurId: uidConducteur,
        nomConvoyee: (userData['nom'] ?? '').toString(),
        trajetId: trajetId,
        reservationId: reservationRef.id,
        nombrePlaces: nombrePlaces,
      );
    } catch (_) {}

    return reservationRef.id;
  }

  // ============================================================
  // DEMANDES DU CONVOYEUR
  // ============================================================

  Stream<List<ReservationModel>> getDemandesTrajet(
    String trajetId,
  ) {
    final User? user = _currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _reservationsCollection
        .where(
          'trajetId',
          isEqualTo: trajetId,
        )
        .where(
          'convoyeurId',
          isEqualTo: user.uid,
        )
        .where(
          'statut',
          isEqualTo: 'en_attente',
        )
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) => ReservationModel.fromMap(
                doc.id,
                doc.data(),
              ),
            )
            .toList();
      },
    );
  }

  // ============================================================
  // RÉSERVATIONS VALIDÉES
  // ============================================================

  Stream<List<ReservationModel>> getReservationsValidees(
    String trajetId,
  ) {
    final User? user = _currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _reservationsCollection
        .where(
          'trajetId',
          isEqualTo: trajetId,
        )
        .where(
          'convoyeurId',
          isEqualTo: user.uid,
        )
        .where(
          'statut',
          isEqualTo: 'acceptee',
        )
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) => ReservationModel.fromMap(
                doc.id,
                doc.data(),
              ),
            )
            .toList();
      },
    );
  }

  // ============================================================
  // MES RÉSERVATIONS
  // ============================================================

  Stream<List<ReservationModel>>
      getMesReservations() {
    final User? user = _currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _reservationsCollection
        .where(
          'convoyeeId',
          isEqualTo: user.uid,
        )
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) =>
                  ReservationModel.fromMap(
                doc.id,
                doc.data(),
              ),
            )
            .toList();
      },
    );
  }

  // ============================================================
  // MES RÉSERVATIONS ACCEPTÉES
  // ============================================================

  Stream<List<ReservationModel>>
      getMesReservationsAcceptees() {
    final User? user = _currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _reservationsCollection
        .where(
          'convoyeeId',
          isEqualTo: user.uid,
        )
        .where(
          'statut',
          isEqualTo: 'acceptee',
        )
        .snapshots()
        .map(
      (snapshot) {
        return snapshot.docs
            .map(
              (doc) =>
                  ReservationModel.fromMap(
                doc.id,
                doc.data(),
              ),
            )
            .toList();
      },
    );
  }

  // ============================================================
  // ACCEPTER UNE RÉSERVATION
  // ============================================================

  Future<void> validerReservation(
    String reservationId,
  ) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        reservationRef =
        _reservationsCollection
            .doc(reservationId);

    // NOUVEAU : capturées pendant la transaction, utilisées après
    // pour déclencher la notification (on ne fait pas d'écriture
    // "hors transaction" comme une notification À L'INTÉRIEUR de
    // la transaction elle-même).
    String convoyeeIdPourNotif = '';
    String trajetIdPourNotif = '';

    // ==========================================================
    // TRANSACTION FIRESTORE
    // ==========================================================
    //
    // FIX: la réservation ET le trajet sont maintenant TOUS LES
    // DEUX lus à l'intérieur de la transaction (via transaction.get),
    // au lieu de lire la réservation en dehors puis seulement le
    // trajet dedans. Avant, deux appels à validerReservation() très
    // rapprochés (double-tap, ou deux appareils) pouvaient tous les
    // deux passer la vérification "statut == en_attente" avant que
    // l'un des deux n'écrive, risquant d'accepter deux fois la même
    // demande. Toutes les lectures étant maintenant dans la
    // transaction, Firestore garantit qu'elles sont cohérentes avec
    // les écritures.

    await _firestore.runTransaction(
      (transaction) async {
        // ======================================================
        // LECTURE RÉSERVATION
        // ======================================================

        final DocumentSnapshot<
                Map<String, dynamic>>
            reservationSnapshot =
            await transaction.get(
          reservationRef,
        );

        if (!reservationSnapshot.exists) {
          throw Exception(
            'Réservation introuvable.',
          );
        }

        final Map<String, dynamic>?
            reservationData =
            reservationSnapshot.data();

        if (reservationData == null) {
          throw Exception(
            'Données de réservation introuvables.',
          );
        }

        // ======================================================
        // VÉRIFIER LE CONVOYEUR
        // ======================================================

        final String convoyeurId =
            (reservationData['convoyeurId'] ??
                    reservationData['uidConducteur'] ??
                    '')
                .toString();

        if (convoyeurId != user.uid) {
          throw Exception(
            'Vous ne pouvez pas accepter cette demande.',
          );
        }

        // ======================================================
        // VÉRIFIER LE STATUT
        // ======================================================

        final String statut =
            (reservationData['statut'] ?? '')
                .toString()
                .toLowerCase()
                .trim();

        if (statut != 'en_attente') {
          throw Exception(
            'Cette réservation a déjà été traitée.',
          );
        }

        // ======================================================
        // TRAJET
        // ======================================================

        final String trajetId =
            (reservationData['trajetId'] ?? '')
                .toString();

        if (trajetId.isEmpty) {
          throw Exception(
            'Identifiant du trajet manquant.',
          );
        }

        // NOUVEAU : capture pour la notification post-transaction.
        convoyeeIdPourNotif =
            (reservationData['convoyeeId'] ??
                    reservationData['uidConvoye'] ??
                    '')
                .toString();
        trajetIdPourNotif = trajetId;

        final DocumentReference<
                Map<String, dynamic>>
            trajetRef =
            _trajetsCollection.doc(trajetId);

        final DocumentSnapshot<
                Map<String, dynamic>>
            trajetSnapshot =
            await transaction.get(
          trajetRef,
        );

        if (!trajetSnapshot.exists) {
          throw Exception(
            'Trajet introuvable.',
          );
        }

        final Map<String, dynamic>?
            trajetData =
            trajetSnapshot.data();

        if (trajetData == null) {
          throw Exception(
            'Données du trajet introuvables.',
          );
        }

        // ======================================================
        // DATE
        // ======================================================

        if (_trajetEstTermine(
          trajetData,
        )) {
          throw Exception(
            'Ce trajet est déjà terminé ou son heure de départ est passée.',
          );
        }

        // ======================================================
        // STATUT TRAJET
        // ======================================================

        final String statutTrajet =
            (trajetData['statut'] ?? '')
                .toString()
                .toLowerCase()
                .trim();

        if (statutTrajet != 'actif') {
          throw Exception(
            'Ce trajet n’est plus actif.',
          );
        }

        // ======================================================
        // PLACES DEMANDÉES
        // ======================================================

        final int nombrePlaces =
            _toInt(
          reservationData[
              'nombrePlaces'],
        );

        if (nombrePlaces <= 0) {
          throw Exception(
            'Nombre de places invalide.',
          );
        }

        // ======================================================
        // PLACES DISPONIBLES
        // ======================================================

        final int placesDisponibles =
            _toInt(
          trajetData[
              'placesDisponibles'],
        );

        if (placesDisponibles <
            nombrePlaces) {
          throw Exception(
            'Il ne reste pas assez de places disponibles.',
          );
        }

        // ======================================================
        // MISE À JOUR RÉSERVATION
        // ======================================================

        transaction.update(
          reservationRef,
          {
            'statut': 'acceptee',
            'dateValidation':
                FieldValue.serverTimestamp(),
          },
        );

        // ======================================================
        // MISE À JOUR TRAJET
        // ======================================================

        transaction.update(
          trajetRef,
          {
            'placesDisponibles':
                placesDisponibles -
                    nombrePlaces,
          },
        );
      },
    );

    // NOUVEAU : notifier le convoyé après confirmation de la
    // transaction. Non bloquant.
    if (convoyeeIdPourNotif.isNotEmpty) {
      try {
        await _notificationService.notifierReservationValidee(
          convoyeeId: convoyeeIdPourNotif,
          trajetId: trajetIdPourNotif,
          reservationId: reservationId,
        );
      } catch (_) {}
    }
  }

  // ============================================================
  // ALIAS ACCEPTER
  // ============================================================

  Future<void> accepterReservation(
    String reservationId,
  ) {
    return validerReservation(
      reservationId,
    );
  }

  // ============================================================
  // REJETER UNE RÉSERVATION
  // ============================================================

  Future<void> rejeterReservation(
    String reservationId,
  ) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        ref =
        _reservationsCollection
            .doc(reservationId);

    final DocumentSnapshot<
            Map<String, dynamic>>
        snapshot =
        await ref.get();

    if (!snapshot.exists) {
      throw Exception(
        'Réservation introuvable.',
      );
    }

    final Map<String, dynamic>? data =
        snapshot.data();

    if (data == null) {
      throw Exception(
        'Données introuvables.',
      );
    }

    final String convoyeurId =
        (data['convoyeurId'] ??
                data['uidConducteur'] ??
                '')
            .toString();

    if (convoyeurId != user.uid) {
      throw Exception(
        'Vous ne pouvez pas rejeter cette demande.',
      );
    }

    final String statut =
        (data['statut'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

    if (statut != 'en_attente') {
      throw Exception(
        'Cette réservation a déjà été traitée.',
      );
    }

    await ref.update({
      'statut': 'rejetee',
      'dateRejet':
          FieldValue.serverTimestamp(),
    });

    // NOUVEAU : notifier le convoyé du rejet. Non bloquant.
    try {
      final String convoyeeId =
          (data['convoyeeId'] ??
                  data['uidConvoye'] ??
                  '')
              .toString();

      final String trajetId =
          (data['trajetId'] ?? '').toString();

      if (convoyeeId.isNotEmpty) {
        await _notificationService.notifierReservationRejetee(
          convoyeeId: convoyeeId,
          trajetId: trajetId,
          reservationId: reservationId,
        );
      }
    } catch (_) {}
  }

  // ============================================================
  // RETIRER UNE RÉSERVATION
  // ============================================================

  Future<void> retirerReservation(
    String reservationId,
  ) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        ref =
        _reservationsCollection
            .doc(reservationId);

    final DocumentSnapshot<
            Map<String, dynamic>>
        snapshot =
        await ref.get();

    if (!snapshot.exists) {
      throw Exception(
        'Réservation introuvable.',
      );
    }

    final Map<String, dynamic>? data =
        snapshot.data();

    if (data == null) {
      throw Exception(
        'Données introuvables.',
      );
    }

    final String convoyeeId =
        (data['convoyeeId'] ??
                data['uidConvoye'] ??
                '')
            .toString();

    if (convoyeeId != user.uid) {
      throw Exception(
        'Vous ne pouvez pas retirer cette réservation.',
      );
    }

    final String statut =
        (data['statut'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

    final String trajetId =
        (data['trajetId'] ?? '')
            .toString();

    final int nombrePlaces =
        _toInt(
      data['nombrePlaces'],
    );

    // ==========================================================
    // SI ACCEPTÉE
    // → RESTITUER LES PLACES
    // ==========================================================

    if (statut == 'acceptee') {
      await _firestore.runTransaction(
        (transaction) async {
          final DocumentReference<
                  Map<String, dynamic>>
              trajetRef =
              _trajetsCollection.doc(
            trajetId,
          );

          // Lecture avant écriture
          final DocumentSnapshot<
                  Map<String, dynamic>>
              trajetSnapshot =
              await transaction.get(
            trajetRef,
          );

          if (trajetSnapshot.exists) {
            final Map<String, dynamic>?
                trajetData =
                trajetSnapshot.data();

            if (trajetData != null) {
              final int places =
                  _toInt(
                trajetData[
                    'placesDisponibles'],
              );

              final int total =
                  _toInt(
                trajetData[
                    'placesTotales'],
              );

              int nouvellesPlaces =
                  places + nombrePlaces;

              if (total > 0 &&
                  nouvellesPlaces > total) {
                nouvellesPlaces = total;
              }

              transaction.update(
                trajetRef,
                {
                  'placesDisponibles':
                      nouvellesPlaces,
                },
              );
            }
          }

          transaction.delete(ref);
        },
      );

      // NOUVEAU : notifier le convoyeur que le convoyé a annulé.
      // Non bloquant.
      try {
        final String convoyeurId =
            (data['convoyeurId'] ??
                    data['uidConducteur'] ??
                    '')
                .toString();

        final String nomConvoyee =
            (data['nomConvoyee'] ?? '').toString();

        if (convoyeurId.isNotEmpty) {
          await _notificationService.notifierReservationAnnulee(
            convoyeurId: convoyeurId,
            nomConvoyee: nomConvoyee,
            trajetId: trajetId,
            reservationId: reservationId,
          );
        }
      } catch (_) {}

      return;
    }

    // ==========================================================
    // EN ATTENTE OU REJETÉE
    // ==========================================================

    await ref.delete();
  }

  // ============================================================
  // TERMINER UNE RÉSERVATION
  // ============================================================

  Future<void> terminerReservation(
    String reservationId,
  ) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final DocumentReference<
            Map<String, dynamic>>
        ref =
        _reservationsCollection
            .doc(reservationId);

    final DocumentSnapshot<
            Map<String, dynamic>>
        snapshot =
        await ref.get();

    if (!snapshot.exists) {
      return;
    }

    final Map<String, dynamic>? data =
        snapshot.data();

    if (data == null) {
      return;
    }

    final String convoyeeId =
        (data['convoyeeId'] ??
                data['uidConvoye'] ??
                '')
            .toString();

    final String convoyeurId =
        (data['convoyeurId'] ??
                data['uidConducteur'] ??
                '')
            .toString();

    if (user.uid != convoyeeId &&
        user.uid != convoyeurId) {
      throw Exception(
        'Vous ne pouvez pas modifier cette réservation.',
      );
    }

    final String statut =
        (data['statut'] ?? '')
            .toString()
            .toLowerCase()
            .trim();

    if (statut == 'terminee' ||
        statut == 'terminée') {
      return;
    }

    await ref.update({
      'statut': 'terminee',
      'dateFin':
          FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // SYNCHRONISER UNE RÉSERVATION EXPIRÉE
  // ============================================================

  Future<void> synchroniserReservationExpiree(
    ReservationModel reservation,
  ) async {
    if (reservation.statut !=
        'acceptee') {
      return;
    }

    final DocumentReference<
            Map<String, dynamic>>
        trajetRef =
        _trajetsCollection.doc(
      reservation.trajetId,
    );

    final DocumentSnapshot<
            Map<String, dynamic>>
        trajetSnapshot =
        await trajetRef.get();

    if (!trajetSnapshot.exists) {
      return;
    }

    final Map<String, dynamic>?
        trajetData =
        trajetSnapshot.data();

    if (trajetData == null) {
      return;
    }

    if (!_trajetEstTermine(
      trajetData,
    )) {
      return;
    }

    // ==========================================================
    // TERMINER LA RÉSERVATION
    // ==========================================================

    try {
      await terminerReservation(
        reservation.id,
      );
    } catch (_) {}

    // ==========================================================
    // TERMINER AUSSI LE TRAJET
    // ==========================================================

    final User? user = _currentUser;

    final String uidConducteur =
        (trajetData['uidConducteur'] ??
                '')
            .toString();

    if (user != null &&
        user.uid == uidConducteur) {
      try {
        await trajetRef.update({
          'statut': 'termine',
          'dateFin':
              FieldValue.serverTimestamp(),
        });
      } catch (_) {}
    }
  }

  // ============================================================
  // OBTENIR UNE RÉSERVATION
  // ============================================================

  Future<ReservationModel?>
      getReservation(
    String reservationId,
  ) async {
    final DocumentSnapshot<
            Map<String, dynamic>>
        snapshot =
        await _reservationsCollection
            .doc(reservationId)
            .get();

    if (!snapshot.exists) {
      return null;
    }

    final Map<String, dynamic>? data =
        snapshot.data();

    if (data == null) {
      return null;
    }

    return ReservationModel.fromMap(
      snapshot.id,
      data,
    );
  }

  // ============================================================
  // VÉRIFIER SI L'UTILISATEUR A RÉSERVÉ
  // ============================================================

  Future<bool> aReserveTrajet(
    String trajetId,
  ) async {
    final User? user = _currentUser;

    if (user == null) {
      return false;
    }

    final QuerySnapshot<
            Map<String, dynamic>>
        result =
        await _reservationsCollection
            .where(
              'trajetId',
              isEqualTo: trajetId,
            )
            .where(
              'convoyeeId',
              isEqualTo: user.uid,
            )
            .where(
              'statut',
              whereIn: [
                'en_attente',
                'acceptee',
              ],
            )
            .limit(1)
            .get();

    return result.docs.isNotEmpty;
  }

  // ============================================================
  // CONVERSION INT
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value.trim()) ?? 0;
    }

    return 0;
  }

  // ============================================================
  // CONVERSION DOUBLE
  // ============================================================

  double _toDouble(dynamic value) {
    if (value is double) {
      return value;
    }

    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(
            value.replaceAll(',', '.').trim(),
          ) ??
          0.0;
    }

    return 0.0;
  }
}