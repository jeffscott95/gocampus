
import 'package:cloud_firestore/cloud_firestore.dart';

class HistoriqueModel {
  final String id;
  final String uid;
  final String type;
  final String titre;
  final String description;

  final String trajetId;
  final String reservationId;

  final String mode;
  final String statut;

  final DateTime date;

  const HistoriqueModel({
    required this.id,
    required this.uid,
    required this.type,
    required this.titre,
    required this.description,
    this.trajetId = '',
    this.reservationId = '',
    this.mode = '',
    this.statut = '',
    required this.date,
  });

  // ============================================================
  // FIRESTORE -> MODEL
  // ============================================================

  factory HistoriqueModel.fromMap(
    String id,
    Map<String, dynamic> map,
  ) {
    DateTime date;

    final dateData = map['date'];

    if (dateData is Timestamp) {
      date = dateData.toDate();
    } else if (dateData is DateTime) {
      date = dateData;
    } else {
      date = DateTime.now();
    }

    return HistoriqueModel(
      id: id,
      uid: map['uid']?.toString() ?? '',
      type: map['type']?.toString() ?? '',
      titre: map['titre']?.toString() ?? '',
      description:
          map['description']?.toString() ?? '',
      trajetId:
          map['trajetId']?.toString() ?? '',
      reservationId:
          map['reservationId']?.toString() ?? '',
      mode: map['mode']?.toString() ?? '',
      statut:
          map['statut']?.toString() ?? '',
      date: date,
    );
  }

  // ============================================================
  // MODEL -> FIRESTORE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'type': type,
      'titre': titre,
      'description': description,
      'trajetId': trajetId,
      'reservationId': reservationId,
      'mode': mode,
      'statut': statut,
      'date': Timestamp.fromDate(date),
    };
  }

  // ============================================================
  // COPIE
  // ============================================================

  HistoriqueModel copyWith({
    String? id,
    String? uid,
    String? type,
    String? titre,
    String? description,
    String? trajetId,
    String? reservationId,
    String? mode,
    String? statut,
    DateTime? date,
  }) {
    return HistoriqueModel(
      id: id ?? this.id,
      uid: uid ?? this.uid,
      type: type ?? this.type,
      titre: titre ?? this.titre,
      description:
          description ?? this.description,
      trajetId: trajetId ?? this.trajetId,
      reservationId:
          reservationId ?? this.reservationId,
      mode: mode ?? this.mode,
      statut: statut ?? this.statut,
      date: date ?? this.date,
    );
  }
}

