import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../models/trajet_model.dart';
import 'historique_service.dart';
import 'notification_service.dart';

class TrajetService {
  // NOUVEAU : pour enregistrer "Trajet terminé" dans l'historique
  // quand un trajet passe à ce statut (bouton manuel ou expiration
  // automatique).
  final HistoriqueService _historiqueService = HistoriqueService();

  // NOUVEAU : pour notifier les passagers acceptés quand le trajet
  // se termine ou est annulé.
  final NotificationService _notificationService =
      NotificationService();

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ============================================================
  // COLLECTIONS
  // ============================================================

  CollectionReference<Map<String, dynamic>>
      get _trajetsCollection =>
          _firestore.collection('trajets');

  CollectionReference<Map<String, dynamic>>
      get _reservationsCollection =>
          _firestore.collection('reservations');

  CollectionReference<Map<String, dynamic>>
      get _usersCollection =>
          _firestore.collection('users');

  // ============================================================
  // UTILISATEUR CONNECTÉ
  // ============================================================

  User? get _currentUser => _auth.currentUser;

  // ============================================================
  // DURÉE DE VIE MAXIMALE D'UN TRAJET
  // ============================================================
  //
  // NOUVEAU : comme un statut WhatsApp, un trajet expire 24h après
  // sa publication, même si son heure de départ n'est pas encore
  // passée (ex : trajet publié pour dans 3 jours -> il expirera
  // quand même au bout de 24h s'il n'a pas eu lieu).

  static const Duration _dureeVieMax = Duration(hours: 24);

  // ============================================================
  // CONVERTIR DATE
  // ============================================================

  DateTime? _convertirDate(dynamic value) {
    if (value == null) {
      return null;
    }

    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value);
    }

    return null;
  }

  // ============================================================
  // DATE + HEURE DU DÉPART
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
        (data['heureDepart'] ?? '').toString().trim();

    if (heure.isEmpty) {
      return DateTime(
        date.year,
        date.month,
        date.day,
      );
    }

    final morceaux = heure.split(':');

    final int heures =
        morceaux.isNotEmpty
            ? int.tryParse(morceaux[0]) ?? 0
            : 0;

    final int minutes =
        morceaux.length > 1
            ? int.tryParse(morceaux[1]) ?? 0
            : 0;

    return DateTime(
      date.year,
      date.month,
      date.day,
      heures,
      minutes,
    );
  }

  // ============================================================
  // TRAJET TERMINÉ ?
  // ============================================================

  bool estTrajetTermine(
    Map<String, dynamic> data,
  ) {
    final statut =
        (data['statut'] ?? '')
            .toString()
            .trim()
            .toLowerCase();

    if (statut == 'termine' ||
        statut == 'annule') {
      return true;
    }

    // ==========================================================
    // NOUVEAU : EXPIRATION 24H APRÈS LA PUBLICATION
    // ==========================================================

    final DateTime? creation =
        _convertirDate(data['dateCreation']);

    if (creation != null &&
        DateTime.now().isAfter(
          creation.add(_dureeVieMax),
        )) {
      return true;
    }

    // ==========================================================
    // EXPIRATION À L'HEURE DE DÉPART (déjà existant)
    // ==========================================================

    final depart =
        _dateHeureDepart(data);

    if (depart == null) {
      return false;
    }

    return !DateTime.now().isBefore(depart);
  }

  // ============================================================
  // NETTOYER UN TRAJET EXPIRÉ
  // ============================================================

  Future<void> _marquerTrajetTermine(
    DocumentSnapshot<Map<String, dynamic>> doc,
  ) async {
    try {
      final data = doc.data();

      if (data == null) {
        return;
      }

      final statut =
          (data['statut'] ?? '')
              .toString()
              .toLowerCase();

      if (statut != 'actif') {
        return;
      }

      await doc.reference.update({
        'statut': 'termine',
        'dateFin':
            FieldValue.serverTimestamp(),
      });

      // ==========================================================
      // NOUVEAU : HISTORIQUE (EXPIRATION AUTOMATIQUE)
      // ==========================================================
      //
      // Cette méthode peut être déclenchée depuis la session de
      // N'IMPORTE QUEL utilisateur qui consulte la liste des
      // trajets (ex : un convoyé qui tombe sur un trajet expiré
      // appartenant à un autre convoyeur). On n'enregistre donc
      // l'entrée d'historique QUE si l'utilisateur actuellement
      // connecté est bien le propriétaire (conducteur) du trajet
      // — sinon on tenterait d'écrire dans l'historique de
      // quelqu'un d'autre, ce qui n'a pas de sens et échouerait
      // de toute façon côté règles Firestore.

      final User? user = _currentUser;

      final String uidConducteur =
          (data['uidConducteur'] ?? '')
              .toString();

      if (user != null &&
          user.uid == uidConducteur) {
        try {
          await _historiqueService
              .enregistrerTrajetTermine(
            trajetId: doc.id,
            depart:
                (data['depart'] ?? '')
                    .toString(),
            destination:
                (data['destination'] ?? '')
                    .toString(),
          );
        } catch (_) {
          // L'historique est secondaire :
          // ne jamais bloquer l'app pour ça.
        }
      }
    } catch (_) {
      // Ne jamais bloquer l'application
      // si la synchronisation échoue.
    }
  }

  // ============================================================
  // CONVERTIR DOCUMENT EN TRAJET
  // ============================================================

  // FIX: le paramètre "masquerSiComplet" permet de distinguer deux
  // usages différents :
  //  - Recherche/liste publique (masquerSiComplet: true, défaut) :
  //    un trajet sans place disponible ne doit pas apparaître,
  //    puisqu'un nouveau convoyé ne peut plus le réserver.
  //  - Vue du convoyeur sur SON PROPRE trajet (masquerSiComplet:
  //    false) : le trajet doit rester visible tant qu'il est actif,
  //    même s'il n'a plus de place — le convoyeur a toujours un
  //    trajet en cours à terminer avec son/ses passager(s).
  // Avant, cette règle était appliquée partout sans distinction :
  // dès qu'un trajet à 1 place se remplissait, il disparaissait
  // aussi de "Mon trajet en cours" côté convoyeur.
  TrajetModel? _convertirDocument(
    DocumentSnapshot<Map<String, dynamic>> doc, {
    bool masquerSiComplet = true,
  }) {
    final data = doc.data();

    if (data == null) {
      return null;
    }

    if (estTrajetTermine(data)) {
      // Synchronisation en arrière-plan.
      _marquerTrajetTermine(doc);
      return null;
    }

    final trajet =
        TrajetModel.fromMap(
      doc.id,
      data,
    );

    if (masquerSiComplet &&
        trajet.placesDisponibles <= 0) {
      return null;
    }

    return trajet;
  }

  // ============================================================
  // PUBLIER UN TRAJET
  // ============================================================

  Future<String> publierTrajet({
    required String depart,
    required String destination,

    required double latitudeDepart,
    required double longitudeDepart,

    required double latitudeDestination,
    required double longitudeDestination,

    required DateTime dateDepart,
    required String heureDepart,

    required int placesTotales,

    required double prix,

    required String modeDeplacement,
    required String descriptionVehicule,
    required String couleurVehicule,
    required String immatriculation,

    String description = '',
  }) async {
    final User? user = _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    // ==========================================================
    // VÉRIFICATION PLACES
    // ==========================================================

    final mode =
        modeDeplacement
            .trim()
            .toLowerCase();

    if (placesTotales < 1) {
      throw Exception(
        'Le nombre de places doit être supérieur à 0.',
      );
    }

    if (mode == 'voiture' &&
        placesTotales > 3) {
      throw Exception(
        'Une voiture ne peut avoir que 3 places maximum.',
      );
    }

    if (mode == 'moto' &&
        placesTotales > 2) {
      throw Exception(
        'Une moto ne peut avoir que 2 places maximum.',
      );
    }

    // ==========================================================
    // DATE + HEURE
    // ==========================================================

    final morceaux =
        heureDepart
            .trim()
            .split(':');

    final int heures =
        morceaux.isNotEmpty
            ? int.tryParse(morceaux[0]) ?? 0
            : 0;

    final int minutes =
        morceaux.length > 1
            ? int.tryParse(morceaux[1]) ?? 0
            : 0;

    final dateHeureDepart =
        DateTime(
      dateDepart.year,
      dateDepart.month,
      dateDepart.day,
      heures,
      minutes,
    );

    if (!dateHeureDepart.isAfter(
      DateTime.now(),
    )) {
      throw Exception(
        'La date et l’heure du trajet doivent être dans le futur.',
      );
    }

    // ==========================================================
    // PROFIL UTILISATEUR
    // ==========================================================

    final userDocument =
        await _usersCollection
            .doc(user.uid)
            .get();

    if (!userDocument.exists) {
      throw Exception(
        'Profil utilisateur introuvable.',
      );
    }

    final userData =
        userDocument.data();

    if (userData == null) {
      throw Exception(
        'Données utilisateur introuvables.',
      );
    }

    // ==========================================================
    // DROIT DE CONVOYER
    // ==========================================================

    final bool peutConvoyer =
        userData['peutConvoyer'] == true;

    if (!peutConvoyer) {
      throw Exception(
        'Vous ne pouvez pas publier un trajet.',
      );
    }

    // ==========================================================
    // TRAJET ACTIF EXISTANT
    // ==========================================================

    final trajets =
        await _trajetsCollection
            .where(
              'uidConducteur',
              isEqualTo: user.uid,
            )
            .where(
              'statut',
              isEqualTo: 'actif',
            )
            .get();

    for (final doc in trajets.docs) {
      final data = doc.data();

      if (estTrajetTermine(data)) {
        await _marquerTrajetTermine(doc);
      } else {
        throw Exception(
          'Vous avez déjà un trajet actif. '
          'Terminez ou annulez ce trajet avant d’en proposer un autre.',
        );
      }
    }

    // ==========================================================
    // CRÉATION
    // ==========================================================

    final document =
        _trajetsCollection.doc();

    final trajet =
        TrajetModel(
      id: document.id,

      uidConducteur:
          user.uid,

      nomConducteur:
          userData['nom'] ?? '',

      photoConducteur:
          userData['photoUrl'] ?? '',

      telephoneConducteur:
          userData['telephone'] ??
              userData['numero'] ??
              '',

      depart:
          depart.trim(),

      destination:
          destination.trim(),

      latitudeDepart:
          latitudeDepart,

      longitudeDepart:
          longitudeDepart,

      latitudeDestination:
          latitudeDestination,

      longitudeDestination:
          longitudeDestination,

      dateDepart:
          dateDepart,

      heureDepart:
          heureDepart.trim(),

      placesTotales:
          placesTotales,

      placesDisponibles:
          placesTotales,

      prix:
          prix,

      modeDeplacement:
          modeDeplacement.trim(),

      descriptionVehicule:
          descriptionVehicule.trim(),

      couleurVehicule:
          couleurVehicule.trim(),

      immatriculation:
          immatriculation.trim(),

      description:
          description.trim(),

      statut:
          'actif',

      dateCreation:
          DateTime.now(),
    );

    await document.set(
      trajet.toMap(),
    );

    return document.id;
  }

  // ============================================================
  // MES TRAJETS
  // ============================================================

  Stream<List<TrajetModel>>
      getMesTrajets() {
    final User? user =
        _currentUser;

    if (user == null) {
      return Stream.value([]);
    }

    return _trajetsCollection
        .where(
          'uidConducteur',
          isEqualTo: user.uid,
        )
        .snapshots()
        .map(
          (snapshot) {
            final List<TrajetModel>
                result = [];

            for (final doc
                in snapshot.docs) {
              // FIX: c'est le trajet du convoyeur lui-même —
              // il doit rester visible même complet.
              final trajet =
                  _convertirDocument(
                doc,
                masquerSiComplet: false,
              );

              if (trajet != null) {
                result.add(trajet);
              }
            }

            return result;
          },
        );
  }

  // ============================================================
  // MON TRAJET ACTIF
  // ============================================================

  Stream<TrajetModel?>
      getMonTrajetActif() {
    final User? user =
        _currentUser;

    if (user == null) {
      return Stream.value(null);
    }

    return _trajetsCollection
        .where(
          'uidConducteur',
          isEqualTo: user.uid,
        )
        .where(
          'statut',
          isEqualTo: 'actif',
        )
        .snapshots()
        .map(
          (snapshot) {
            for (final doc
                in snapshot.docs) {
              // FIX: c'est le trajet du convoyeur lui-même —
              // il doit rester visible même complet.
              final trajet =
                  _convertirDocument(
                doc,
                masquerSiComplet: false,
              );

              if (trajet != null) {
                return trajet;
              }
            }

            return null;
          },
        );
  }

  // ============================================================
  // ALIAS
  // ============================================================

  Stream<TrajetModel?>
      getTrajetEnCours() {
    return getMonTrajetActif();
  }

  // ============================================================
  // TOUS LES TRAJETS ACTIFS
  // ============================================================

  Stream<List<TrajetModel>>
      getTrajetsActifs() {
    return _trajetsCollection
        .where(
          'statut',
          isEqualTo: 'actif',
        )
        .snapshots()
        .map(
          (snapshot) {
            final List<TrajetModel>
                result = [];

            for (final doc
                in snapshot.docs) {
              final trajet =
                  _convertirDocument(doc);

              if (trajet != null) {
                result.add(trajet);
              }
            }

            return result;
          },
        );
  }

  // ============================================================
  // RECHERCHE DÉPART + DESTINATION
  // ============================================================

  Stream<List<TrajetModel>>
      rechercherTrajets({
    required String depart,
    required String destination,
  }) {
    final departRecherche =
        depart.trim().toLowerCase();

    final destinationRecherche =
        destination.trim().toLowerCase();

    final User? user =
        _currentUser;

    return _trajetsCollection
        .where(
          'statut',
          isEqualTo: 'actif',
        )
        .snapshots()
        .map(
          (snapshot) {
            final List<TrajetModel>
                trajets = [];

            for (final doc
                in snapshot.docs) {
              final data =
                  doc.data();

              // Ne pas afficher
              // son propre trajet.
              if (user != null &&
                  data['uidConducteur'] ==
                      user.uid) {
                continue;
              }

              final trajet =
                  _convertirDocument(doc);

              if (trajet != null) {
                trajets.add(trajet);
              }
            }

            // ==================================================
            // 1. DÉPART + DESTINATION EXACTS
            // ==================================================

            final exact =
                trajets.where(
              (trajet) {
                return trajet.depart
                            .trim()
                            .toLowerCase() ==
                        departRecherche &&
                    trajet.destination
                            .trim()
                            .toLowerCase() ==
                        destinationRecherche;
              },
            ).toList();

            if (exact.isNotEmpty) {
              return exact;
            }

            // ==================================================
            // 2. MÊME DESTINATION
            // ==================================================

            return trajets.where(
              (trajet) {
                return trajet.destination
                        .trim()
                        .toLowerCase() ==
                    destinationRecherche;
              },
            ).toList();
          },
        );
  }

  // ============================================================
  // RECHERCHE PAR DESTINATION
  // ============================================================

  Stream<List<TrajetModel>>
      rechercherTrajetsParDestination(
    String destination,
  ) {
    final destinationRecherche =
        destination.trim().toLowerCase();

    final User? user =
        _currentUser;

    return _trajetsCollection
        .where(
          'statut',
          isEqualTo: 'actif',
        )
        .snapshots()
        .map(
          (snapshot) {
            final List<TrajetModel>
                result = [];

            for (final doc
                in snapshot.docs) {
              final data =
                  doc.data();

              if (user != null &&
                  data['uidConducteur'] ==
                      user.uid) {
                continue;
              }

              final trajet =
                  _convertirDocument(doc);

              if (trajet == null) {
                continue;
              }

              final destinationTrajet =
                  trajet.destination
                      .trim()
                      .toLowerCase();

              if (destinationTrajet ==
                  destinationRecherche) {
                result.add(trajet);
              }
            }

            return result;
          },
        );
  }

  // ============================================================
  // TERMINER TRAJET
  // ============================================================

  Future<void> terminerTrajet(
    String trajetId,
  ) async {
    final User? user =
        _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final trajetRef =
        _trajetsCollection.doc(trajetId);

    final snapshot =
        await trajetRef.get();

    if (!snapshot.exists) {
      throw Exception(
        'Trajet introuvable.',
      );
    }

    final data =
        snapshot.data();

    if (data == null) {
      throw Exception(
        'Données du trajet introuvables.',
      );
    }

    if (data['uidConducteur'] !=
        user.uid) {
      throw Exception(
        'Vous ne pouvez pas terminer ce trajet.',
      );
    }

    await trajetRef.update({
      'statut': 'termine',
      'dateFin':
          FieldValue.serverTimestamp(),
    });

    // NOUVEAU : historique (bouton manuel "Terminer"). Ici on sait
    // à coup sûr que l'utilisateur connecté est le propriétaire
    // (vérifié juste au-dessus), donc pas besoin de vérification
    // supplémentaire.
    try {
      await _historiqueService.enregistrerTrajetTermine(
        trajetId: trajetId,
        depart: (data['depart'] ?? '').toString(),
        destination: (data['destination'] ?? '').toString(),
      );
    } catch (_) {
      // L'historique est secondaire : ne jamais bloquer l'app.
    }

    final reservations =
        await _reservationsCollection
            .where(
              'trajetId',
              isEqualTo: trajetId,
            )
            .where(
              'statut',
              isEqualTo: 'acceptee',
            )
            .get();

    if (reservations.docs.isNotEmpty) {
      final batch =
          _firestore.batch();

      for (final doc
          in reservations.docs) {
        batch.update(
          doc.reference,
          {
            'statut': 'terminee',
            'dateFin':
                FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();

      // NOUVEAU : notifier chaque passager accepté que le trajet
      // est terminé. Non bloquant.
      for (final doc in reservations.docs) {
        try {
          final reservationData = doc.data();

          final String convoyeeId =
              (reservationData['convoyeeId'] ??
                      reservationData['uidConvoye'] ??
                      '')
                  .toString();

          if (convoyeeId.isNotEmpty) {
            await _notificationService.notifierTrajetTermine(
              convoyeeId: convoyeeId,
              trajetId: trajetId,
            );
          }
        } catch (_) {}
      }
    }
  }

  // ============================================================
  // ANNULER TRAJET
  // ============================================================

  Future<void> annulerTrajet(
    String trajetId,
  ) async {
    final User? user =
        _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final trajetRef =
        _trajetsCollection.doc(trajetId);

    final snapshot =
        await trajetRef.get();

    if (!snapshot.exists) {
      throw Exception(
        'Trajet introuvable.',
      );
    }

    final data =
        snapshot.data();

    if (data == null) {
      throw Exception(
        'Données du trajet introuvables.',
      );
    }

    if (data['uidConducteur'] !=
        user.uid) {
      throw Exception(
        'Vous ne pouvez pas annuler ce trajet.',
      );
    }

    await trajetRef.update({
      'statut': 'annule',
      'dateAnnulation':
          FieldValue.serverTimestamp(),
    });

    final reservations =
        await _reservationsCollection
            .where(
              'trajetId',
              isEqualTo: trajetId,
            )
            .get();

    if (reservations.docs.isNotEmpty) {
      final batch =
          _firestore.batch();

      for (final doc
          in reservations.docs) {
        batch.update(
          doc.reference,
          {
            'statut': 'annulee',
            'dateAnnulation':
                FieldValue.serverTimestamp(),
          },
        );
      }

      await batch.commit();

      // NOUVEAU : notifier chaque passager (quel que soit son
      // statut avant annulation) que le trajet est annulé.
      // Non bloquant.
      for (final doc in reservations.docs) {
        try {
          final reservationData = doc.data();

          final String convoyeeId =
              (reservationData['convoyeeId'] ??
                      reservationData['uidConvoye'] ??
                      '')
                  .toString();

          if (convoyeeId.isNotEmpty) {
            await _notificationService.notifierTrajetAnnule(
              convoyeeId: convoyeeId,
              trajetId: trajetId,
            );
          }
        } catch (_) {}
      }
    }
  }

  // ============================================================
  // SUPPRIMER TRAJET
  // ============================================================

  Future<void> supprimerTrajet(
    String trajetId,
  ) async {
    final User? user =
        _currentUser;

    if (user == null) {
      throw Exception(
        'Utilisateur non connecté.',
      );
    }

    final trajetRef =
        _trajetsCollection.doc(trajetId);

    final snapshot =
        await trajetRef.get();

    if (!snapshot.exists) {
      throw Exception(
        'Trajet introuvable.',
      );
    }

    final data =
        snapshot.data();

    if (data == null) {
      throw Exception(
        'Données du trajet introuvables.',
      );
    }

    if (data['uidConducteur'] !=
        user.uid) {
      throw Exception(
        'Vous ne pouvez pas supprimer ce trajet.',
      );
    }

    final reservations =
        await _reservationsCollection
            .where(
              'trajetId',
              isEqualTo: trajetId,
            )
            .get();

    final batch =
        _firestore.batch();

    for (final doc
        in reservations.docs) {
      batch.delete(
        doc.reference,
      );
    }

    batch.delete(
      trajetRef,
    );

    await batch.commit();
  }
}