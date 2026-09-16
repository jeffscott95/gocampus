import 'package:cloud_firestore/cloud_firestore.dart';

class UniversiteModel {
  final String id;
  final String nom;
  final String ville;
  final bool actif;
  final DateTime? dateCreation;
  final DateTime? dateModification;

  const UniversiteModel({
    required this.id,
    required this.nom,
    required this.ville,
    required this.actif,
    this.dateCreation,
    this.dateModification,
  });

  factory UniversiteModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};

    return UniversiteModel(
      id: snapshot.id,
      nom: data['nom'] as String? ?? '',
      ville: data['ville'] as String? ?? '',
      actif: data['actif'] as bool? ?? true,
      dateCreation: _convertirDate(data['dateCreation']),
      dateModification: _convertirDate(
        data['dateModification'],
      ),
    );
  }

  static DateTime? _convertirDate(dynamic valeur) {
    if (valeur is Timestamp) {
      return valeur.toDate();
    }

    if (valeur is DateTime) {
      return valeur;
    }

    return null;
  }

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'ville': ville,
      'actif': actif,
      'dateCreation': dateCreation != null
          ? Timestamp.fromDate(dateCreation!)
          : FieldValue.serverTimestamp(),
      'dateModification': dateModification != null
          ? Timestamp.fromDate(dateModification!)
          : FieldValue.serverTimestamp(),
    };
  }

  UniversiteModel copyWith({
    String? id,
    String? nom,
    String? ville,
    bool? actif,
    DateTime? dateCreation,
    DateTime? dateModification,
  }) {
    return UniversiteModel(
      id: id ?? this.id,
      nom: nom ?? this.nom,
      ville: ville ?? this.ville,
      actif: actif ?? this.actif,
      dateCreation: dateCreation ?? this.dateCreation,
      dateModification:
          dateModification ?? this.dateModification,
    );
  }
}