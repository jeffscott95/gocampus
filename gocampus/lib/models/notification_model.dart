import 'package:cloud_firestore/cloud_firestore.dart';

class NotificationModel {
  // ============================================================
  // IDENTIFIANT
  // ============================================================

  final String id;

  // ============================================================
  // DESTINATAIRE
  // ============================================================

  final String userId;

  // ============================================================
  // CONTENU
  // ============================================================

  final String titre;
  final String message;

  // ============================================================
  // TYPE DE NOTIFICATION
  // ============================================================

  /*
    Valeurs possibles :

    reservation
    reservation_validee
    reservation_rejetee
    reservation_annulee

    trajet
    trajet_annule
    trajet_termine

    systeme
    information
  */

  final String type;

  // ============================================================
  // INFORMATIONS OPTIONNELLES
  // ============================================================

  final String? trajetId;
  final String? reservationId;

  // ============================================================
  // ÉTAT
  // ============================================================

  final bool lue;

  // ============================================================
  // DATE
  // ============================================================

  final DateTime dateCreation;

  // ============================================================
  // CONSTRUCTEUR
  // ============================================================

  const NotificationModel({
    required this.id,
    required this.userId,
    required this.titre,
    required this.message,
    required this.type,
    this.trajetId,
    this.reservationId,
    required this.lue,
    required this.dateCreation,
  });

  // ============================================================
  // FIRESTORE → MODEL
  // ============================================================

  factory NotificationModel.fromMap(
    String id,
    Map<String, dynamic> data,
  ) {
    return NotificationModel(
      id: id,

      userId:
          data['userId']?.toString() ?? '',

      titre:
          data['titre']?.toString() ?? '',

      message:
          data['message']?.toString() ?? '',

      type:
          data['type']?.toString() ?? 'information',

      trajetId:
          _convertirStringNullable(
        data['trajetId'],
      ),

      reservationId:
          _convertirStringNullable(
        data['reservationId'],
      ),

      lue:
          _convertirBool(
        data['lue'],
      ),

      dateCreation:
          _convertirDate(
        data['dateCreation'],
      ),
    );
  }

  // ============================================================
  // MODEL → FIRESTORE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'titre': titre,
      'message': message,
      'type': type,
      'trajetId': trajetId,
      'reservationId': reservationId,
      'lue': lue,
      'dateCreation':
          Timestamp.fromDate(
        dateCreation,
      ),
    };
  }

  // ============================================================
  // COPY WITH
  // ============================================================

  NotificationModel copyWith({
    String? id,
    String? userId,
    String? titre,
    String? message,
    String? type,
    String? trajetId,
    String? reservationId,
    bool? lue,
    DateTime? dateCreation,
  }) {
    return NotificationModel(
      id: id ?? this.id,

      userId:
          userId ?? this.userId,

      titre:
          titre ?? this.titre,

      message:
          message ?? this.message,

      type:
          type ?? this.type,

      trajetId:
          trajetId ?? this.trajetId,

      reservationId:
          reservationId ??
              this.reservationId,

      lue:
          lue ?? this.lue,

      dateCreation:
          dateCreation ??
              this.dateCreation,
    );
  }

  // ============================================================
  // CONVERSION STRING NULLABLE
  // ============================================================

  static String? _convertirStringNullable(
    dynamic value,
  ) {
    if (value == null) {
      return null;
    }

    final String resultat =
        value.toString().trim();

    if (resultat.isEmpty) {
      return null;
    }

    return resultat;
  }

  // ============================================================
  // CONVERSION DATE
  // ============================================================

  static DateTime _convertirDate(
    dynamic value,
  ) {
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
      final DateTime? date =
          DateTime.tryParse(value);

      if (date != null) {
        return date;
      }
    }

    // Si la date est absente ou invalide
    return DateTime.now();
  }

  // ============================================================
  // CONVERSION BOOL
  // ============================================================

  static bool _convertirBool(
    dynamic value,
  ) {
    // Booléen Firestore normal
    if (value is bool) {
      return value;
    }

    // Valeur numérique
    if (value is num) {
      return value != 0;
    }

    // Valeur String
    if (value is String) {
      final String valeur =
          value.toLowerCase().trim();

      if (valeur == 'true' ||
          valeur == '1' ||
          valeur == 'oui') {
        return true;
      }

      if (valeur == 'false' ||
          valeur == '0' ||
          valeur == 'non') {
        return false;
      }
    }

    return false;
  }
}