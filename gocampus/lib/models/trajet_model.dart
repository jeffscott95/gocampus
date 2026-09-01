import 'package:cloud_firestore/cloud_firestore.dart';

class TrajetModel {
  // ============================================================
  // IDENTIFICATION
  // ============================================================

  final String id;

  // ============================================================
  // CONVOYEUR
  // ============================================================

  final String uidConducteur;
  final String nomConducteur;
  final String photoConducteur;
  final String telephoneConducteur;

  // ============================================================
  // TRAJET
  // ============================================================

  final String depart;
  final String destination;

  final double latitudeDepart;
  final double longitudeDepart;

  final double latitudeDestination;
  final double longitudeDestination;

  // ============================================================
  // DATE / HEURE
  // ============================================================

  final DateTime dateDepart;
  final String heureDepart;

  // ============================================================
  // PLACES / PRIX
  // ============================================================

  final int placesTotales;
  final int placesDisponibles;

  final double prix;

  // ============================================================
  // VÉHICULE
  // ============================================================

  final String modeDeplacement;
  final String descriptionVehicule;
  final String couleurVehicule;
  final String immatriculation;

  // ============================================================
  // DESCRIPTION / STATUT
  // ============================================================

  final String description;
  final String statut;

  final DateTime dateCreation;

  // ============================================================
  // CONSTRUCTEUR
  // ============================================================

  TrajetModel({
    required this.id,
    required this.uidConducteur,
    required this.nomConducteur,
    required this.photoConducteur,
    required this.telephoneConducteur,
    required this.depart,
    required this.destination,
    required this.latitudeDepart,
    required this.longitudeDepart,
    required this.latitudeDestination,
    required this.longitudeDestination,
    required this.dateDepart,
    required this.heureDepart,
    required this.placesTotales,
    required this.placesDisponibles,
    required this.prix,
    required this.modeDeplacement,
    required this.descriptionVehicule,
    required this.couleurVehicule,
    required this.immatriculation,
    required this.description,
    required this.statut,
    required this.dateCreation,
  });

  // ============================================================
  // FIRESTORE -> MODEL
  // ============================================================

  factory TrajetModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    return TrajetModel(
      id: id,

      uidConducteur:
          map['uidConducteur'] ?? '',

      nomConducteur:
          map['nomConducteur'] ?? '',

      photoConducteur:
          map['photoConducteur'] ?? '',

      telephoneConducteur:
          map['telephoneConducteur'] ?? '',

      depart:
          map['depart'] ?? '',

      destination:
          map['destination'] ?? '',

      latitudeDepart:
          _toDouble(
            map['latitudeDepart'],
          ),

      longitudeDepart:
          _toDouble(
            map['longitudeDepart'],
          ),

      latitudeDestination:
          _toDouble(
            map['latitudeDestination'],
          ),

      longitudeDestination:
          _toDouble(
            map['longitudeDestination'],
          ),

      dateDepart:
          _toDateTime(
            map['dateDepart'],
          ),

      heureDepart:
          map['heureDepart'] ?? '',

      placesTotales:
          _toInt(
            map['placesTotales'],
          ),

      placesDisponibles:
          _toInt(
            map['placesDisponibles'],
          ),

      prix:
          _toDouble(
            map['prix'],
          ),

      modeDeplacement:
          map['modeDeplacement'] ?? '',

      descriptionVehicule:
          map['descriptionVehicule'] ?? '',

      couleurVehicule:
          map['couleurVehicule'] ?? '',

      immatriculation:
          map['immatriculation'] ?? '',

      description:
          map['description'] ?? '',

      statut:
          map['statut'] ?? 'actif',

      dateCreation:
          _toDateTime(
            map['dateCreation'],
          ),
    );
  }

  // ============================================================
  // MODEL -> FIRESTORE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'uidConducteur':
          uidConducteur,

      'nomConducteur':
          nomConducteur,

      'photoConducteur':
          photoConducteur,

      'telephoneConducteur':
          telephoneConducteur,

      'depart':
          depart,

      'destination':
          destination,

      'latitudeDepart':
          latitudeDepart,

      'longitudeDepart':
          longitudeDepart,

      'latitudeDestination':
          latitudeDestination,

      'longitudeDestination':
          longitudeDestination,

      'dateDepart':
          Timestamp.fromDate(
            dateDepart,
          ),

      'heureDepart':
          heureDepart,

      'placesTotales':
          placesTotales,

      'placesDisponibles':
          placesDisponibles,

      'prix':
          prix,

      'modeDeplacement':
          modeDeplacement,

      'descriptionVehicule':
          descriptionVehicule,

      'couleurVehicule':
          couleurVehicule,

      'immatriculation':
          immatriculation,

      'description':
          description,

      'statut':
          statut,

      'dateCreation':
          Timestamp.fromDate(
            dateCreation,
          ),
    };
  }

  // ============================================================
  // CONVERSION DOUBLE
  // ============================================================

  static double _toDouble(
    dynamic value,
  ) {
    if (value is num) {
      return value.toDouble();
    }

    if (value is String) {
      return double.tryParse(value) ?? 0;
    }

    return 0;
  }

  // ============================================================
  // CONVERSION INT
  // ============================================================

  static int _toInt(
    dynamic value,
  ) {
    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    if (value is String) {
      return int.tryParse(value) ?? 0;
    }

    return 0;
  }

  // ============================================================
  // CONVERSION DATE
  // ============================================================

  static DateTime _toDateTime(
    dynamic value,
  ) {
    if (value is Timestamp) {
      return value.toDate();
    }

    if (value is DateTime) {
      return value;
    }

    if (value is String) {
      return DateTime.tryParse(value) ??
          DateTime.now();
    }

    return DateTime.now();
  }

  // ============================================================
  // COPIE
  // ============================================================

  TrajetModel copyWith({
    String? id,
    String? uidConducteur,
    String? nomConducteur,
    String? photoConducteur,
    String? telephoneConducteur,
    String? depart,
    String? destination,
    double? latitudeDepart,
    double? longitudeDepart,
    double? latitudeDestination,
    double? longitudeDestination,
    DateTime? dateDepart,
    String? heureDepart,
    int? placesTotales,
    int? placesDisponibles,
    double? prix,
    String? modeDeplacement,
    String? descriptionVehicule,
    String? couleurVehicule,
    String? immatriculation,
    String? description,
    String? statut,
    DateTime? dateCreation,
  }) {
    return TrajetModel(
      id: id ?? this.id,
      uidConducteur:
          uidConducteur ?? this.uidConducteur,
      nomConducteur:
          nomConducteur ?? this.nomConducteur,
      photoConducteur:
          photoConducteur ?? this.photoConducteur,
      telephoneConducteur:
          telephoneConducteur ??
              this.telephoneConducteur,
      depart:
          depart ?? this.depart,
      destination:
          destination ?? this.destination,
      latitudeDepart:
          latitudeDepart ??
              this.latitudeDepart,
      longitudeDepart:
          longitudeDepart ??
              this.longitudeDepart,
      latitudeDestination:
          latitudeDestination ??
              this.latitudeDestination,
      longitudeDestination:
          longitudeDestination ??
              this.longitudeDestination,
      dateDepart:
          dateDepart ?? this.dateDepart,
      heureDepart:
          heureDepart ?? this.heureDepart,
      placesTotales:
          placesTotales ??
              this.placesTotales,
      placesDisponibles:
          placesDisponibles ??
              this.placesDisponibles,
      prix:
          prix ?? this.prix,
      modeDeplacement:
          modeDeplacement ??
              this.modeDeplacement,
      descriptionVehicule:
          descriptionVehicule ??
              this.descriptionVehicule,
      couleurVehicule:
          couleurVehicule ??
              this.couleurVehicule,
      immatriculation:
          immatriculation ??
              this.immatriculation,
      description:
          description ?? this.description,
      statut:
          statut ?? this.statut,
      dateCreation:
          dateCreation ??
              this.dateCreation,
    );
  }
}