import 'package:cloud_firestore/cloud_firestore.dart';

class UserModel {
  final String uid;
  final String nom;
  final String email;
  final String telephone;
  final String universite;
  final String photoUrl;

  final String modeActuel;

  final bool peutConvoyer;
  final bool peutEtreConvoye;

  final DateTime? createdAt;

  UserModel({
    required this.uid,
    required this.nom,
    required this.email,
    required this.telephone,
    required this.universite,
    required this.photoUrl,
    required this.modeActuel,
    required this.peutConvoyer,
    required this.peutEtreConvoye,
    this.createdAt,
  });

  // ============================================================
  // COPY WITH (Pratique pour mettre à jour photoUrl ou modeActuel)
  // ============================================================

  UserModel copyWith({
    String? uid,
    String? nom,
    String? email,
    String? telephone,
    String? universite,
    String? photoUrl,
    String? modeActuel,
    bool? peutConvoyer,
    bool? peutEtreConvoye,
    DateTime? createdAt,
  }) {
    return UserModel(
      uid: uid ?? this.uid,
      nom: nom ?? this.nom,
      email: email ?? this.email,
      telephone: telephone ?? this.telephone,
      universite: universite ?? this.universite,
      photoUrl: photoUrl ?? this.photoUrl,
      modeActuel: modeActuel ?? this.modeActuel,
      peutConvoyer: peutConvoyer ?? this.peutConvoyer,
      peutEtreConvoye: peutEtreConvoye ?? this.peutEtreConvoye,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  // ============================================================
  // FIRESTORE -> USER MODEL
  // ============================================================

  factory UserModel.fromFirestore(
    DocumentSnapshot<Map<String, dynamic>> snapshot,
  ) {
    final data = snapshot.data() ?? {};

    return UserModel(
      uid: snapshot.id,
      nom: data['nom'] ?? '',
      email: data['email'] ?? '',
      telephone: data['telephone'] ?? '',
      universite: data['universite'] ?? '',
      photoUrl: data['photoUrl'] ?? '',
      modeActuel: data['modeActuel'] ?? 'convoye',
      peutConvoyer: data['peutConvoyer'] ?? true,
      peutEtreConvoye: data['peutEtreConvoye'] ?? true,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // ============================================================
  // USER MODEL -> FIRESTORE
  // ============================================================

  Map<String, dynamic> toMap() {
    return {
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'universite': universite,
      'photoUrl': photoUrl,
      'modeActuel': modeActuel,
      'peutConvoyer': peutConvoyer,
      'peutEtreConvoye': peutEtreConvoye,
      'createdAt': createdAt != null
          ? Timestamp.fromDate(createdAt!)
          : FieldValue.serverTimestamp(),
    };
  }
}