import 'package:cloud_firestore/cloud_firestore.dart';

class ReservationModel {
  // ============================================================
  // IDENTIFIANTS
  // ============================================================

  final String id;
  final String convoyeeId;
  final String convoyeurId;
  final String trajetId;

  // ============================================================
  // INFORMATIONS CONVOYÉ
  // ============================================================

  final String nomConvoyee;
  final String telephoneConvoyee;
  final String photoConvoyee;

  // ============================================================
  // INFORMATIONS TRAJET
  // ============================================================

  final String depart;
  final String destination;

  final DateTime dateDepart;
  final String heureDepart;

  // ============================================================
  // RÉSERVATION
  // ============================================================

  final int nombrePlaces;
  final double montant;

  /*
    STATUTS UTILISÉS DANS L'APPLICATION :

    en_attente
    acceptee
    rejetee
    annulee
    terminee
  */

  final String statut;

  final DateTime dateCreation;

  // ============================================================
  // CONSTRUCTEUR
  // ============================================================

  const ReservationModel({
    required this.id,
    required this.convoyeeId,
    required this.convoyeurId,
    required this.trajetId,
    required this.nomConvoyee,
    required this.telephoneConvoyee,
    required this.photoConvoyee,
    required this.depart,
    required this.destination,
    required this.dateDepart,
    required this.heureDepart,
    required this.nombrePlaces,
    required this.montant,
    required this.statut,
    required this.dateCreation,
  });

  // ============================================================
  // FIRESTORE -> MODEL
  // ============================================================

  factory ReservationModel.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return ReservationModel(
      id: id,

      convoyeeId: _toStringValue(
        data['convoyeeId'] ??
            data['uidConvoye'],
      ),

      convoyeurId: _toStringValue(
        data['convoyeurId'] ??
            data['uidConducteur'],
      ),

      trajetId: _toStringValue(
        data['trajetId'],
      ),

      nomConvoyee: _toStringValue(
        data['nomConvoyee'],
      ),

      telephoneConvoyee: _toStringValue(
        data['telephoneConvoyee'],
      ),

      photoConvoyee: _toStringValue(
        data['photoConvoyee'],
      ),

      depart: _toStringValue(
        data['depart'],
      ),

      destination: _toStringValue(
        data['destination'],
      ),

      dateDepart: _convertirDate(
        data['dateDepart'],
      ),

      heureDepart: _toStringValue(
        data['heureDepart'],
      ),

      nombrePlaces: _convertirInt(
        data['nombrePlaces'],
      ),

      montant: _convertirDouble(
        data['montant'],
      ),

      statut: _normaliserStatut(
        data['statut'],
      ),

      dateCreation: _convertirDate(
        data['dateCreation'],
      ),
    );
  }

  // ============================================================
  // MODEL -> FIRESTORE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'id': id,

      'convoyeeId': convoyeeId,
      'convoyeurId': convoyeurId,
      'trajetId': trajetId,

      // Compatibilité avec les anciennes données
      'uidConvoye': convoyeeId,
      'uidConducteur': convoyeurId,

      'nomConvoyee': nomConvoyee,
      'telephoneConvoyee': telephoneConvoyee,
      'photoConvoyee': photoConvoyee,

      'depart': depart,
      'destination': destination,

      'dateDepart': Timestamp.fromDate(
        dateDepart,
      ),

      'heureDepart': heureDepart,

      'nombrePlaces': nombrePlaces,
      'montant': montant,

      'statut': statut,

      'dateCreation': Timestamp.fromDate(
        dateCreation,
      ),
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  ReservationModel copyWith({
    String? id,
    String? convoyeeId,
    String? convoyeurId,
    String? trajetId,
    String? nomConvoyee,
    String? telephoneConvoyee,
    String? photoConvoyee,
    String? depart,
    String? destination,
    DateTime? dateDepart,
    String? heureDepart,
    int? nombrePlaces,
    double? montant,
    String? statut,
    DateTime? dateCreation,
  }) {
    return ReservationModel(
      id: id ?? this.id,

      convoyeeId:
          convoyeeId ?? this.convoyeeId,

      convoyeurId:
          convoyeurId ?? this.convoyeurId,

      trajetId:
          trajetId ?? this.trajetId,

      nomConvoyee:
          nomConvoyee ?? this.nomConvoyee,

      telephoneConvoyee:
          telephoneConvoyee ??
              this.telephoneConvoyee,

      photoConvoyee:
          photoConvoyee ??
              this.photoConvoyee,

      depart:
          depart ?? this.depart,

      destination:
          destination ?? this.destination,

      dateDepart:
          dateDepart ?? this.dateDepart,

      heureDepart:
          heureDepart ?? this.heureDepart,

      nombrePlaces:
          nombrePlaces ?? this.nombrePlaces,

      montant:
          montant ?? this.montant,

      statut:
          statut ?? this.statut,

      dateCreation:
          dateCreation ?? this.dateCreation,
    );
  }

  // ============================================================
  // CONVERSION STRING
  // ============================================================

  static String _toStringValue(
    dynamic value,
  ) {
    if (value == null) {
      return '';
    }

    return value.toString().trim();
  }

  // ============================================================
  // CONVERSION DATE
  // ============================================================

  static DateTime _convertirDate(
    dynamic value,
  ) {
    try {
      if (value == null) {
        return DateTime.now();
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
        final String texte =
            value.trim();

        if (texte.isEmpty) {
          return DateTime.now();
        }

        final DateTime? date =
            DateTime.tryParse(texte);

        return date ?? DateTime.now();
      }
    } catch (_) {
      return DateTime.now();
    }

    return DateTime.now();
  }

  // ============================================================
  // CONVERSION INT
  // ============================================================

  static int _convertirInt(
    dynamic value,
  ) {
    try {
      if (value == null) {
        return 0;
      }

      if (value is int) {
        return value;
      }

      if (value is num) {
        return value.toInt();
      }

      if (value is String) {
        final String texte =
            value.trim();

        if (texte.isEmpty) {
          return 0;
        }

        return int.tryParse(
              texte,
            ) ??
            0;
      }
    } catch (_) {
      return 0;
    }

    return 0;
  }

  // ============================================================
  // CONVERSION DOUBLE
  // ============================================================

  static double _convertirDouble(
    dynamic value,
  ) {
    try {
      if (value == null) {
        return 0.0;
      }

      if (value is double) {
        return value;
      }

      if (value is int) {
        return value.toDouble();
      }

      if (value is num) {
        return value.toDouble();
      }

      if (value is String) {
        final String texte =
            value
                .trim()
                .replaceAll(',', '.');

        if (texte.isEmpty) {
          return 0.0;
        }

        return double.tryParse(
              texte,
            ) ??
            0.0;
      }
    } catch (_) {
      return 0.0;
    }

    return 0.0;
  }

  // ============================================================
  // NORMALISATION DU STATUT
  // ============================================================

  static String _normaliserStatut(
    dynamic value,
  ) {
    if (value == null) {
      return 'en_attente';
    }

    String statut =
        value
            .toString()
            .trim()
            .toLowerCase();

    // ==========================================================
    // COMPATIBILITÉ ANCIEN STATUT
    // ==========================================================

    if (statut == 'validee' ||
        statut == 'validée') {
      return 'acceptee';
    }

    if (statut == 'rejetée') {
      return 'rejetee';
    }

    if (statut == 'annulée') {
      return 'annulee';
    }

    if (statut == 'terminée') {
      return 'terminee';
    }

    // ==========================================================
    // STATUTS AUTORISÉS
    // ==========================================================

    const statutsAutorises = {
      'en_attente',
      'acceptee',
      'rejetee',
      'annulee',
      'terminee',
    };

    if (statutsAutorises.contains(
      statut,
    )) {
      return statut;
    }

    // ==========================================================
    // VALEUR PAR DÉFAUT
    // ==========================================================

    return 'en_attente';
  }

  // ============================================================
  // GETTERS UTILES
  // ============================================================

  bool get estEnAttente {
    return statut == 'en_attente';
  }

  bool get estAcceptee {
    return statut == 'acceptee';
  }

  bool get estRejetee {
    return statut == 'rejetee';
  }

  bool get estAnnulee {
    return statut == 'annulee';
  }

  bool get estTerminee {
    return statut == 'terminee';
  }

  bool get estActive {
    return statut == 'en_attente' ||
        statut == 'acceptee';
  }
}