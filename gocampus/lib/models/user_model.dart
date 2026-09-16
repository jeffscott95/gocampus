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
      // FIX: si le champ est absent en base (utilisateur créé
      // sans le préciser, migration, etc.), on considère qu'il ne
      // peut PAS convoyer/être convoyé par défaut. L'ancien
      // défaut (`?? true`) donnait implicitement le droit de
      // publier des trajets à n'importe quel document utilisateur
      // incomplet.
      peutConvoyer: data['peutConvoyer'] ?? false,
      peutEtreConvoye: data['peutEtreConvoye'] ?? false,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate(),
    );
  }

  // ============================================================
  // USER MODEL -> FIRESTORE (CRÉATION)
  // ============================================================
  //
  // FIX: séparée de toMapForUpdate(). Utilisée uniquement lors de
  // la création du document utilisateur — c'est la seule situation
  // où l'on doit écrire createdAt (avec FieldValue.serverTimestamp()
  // pour garantir une horloge serveur fiable).

  Map<String, dynamic> toMapForCreate() {
    return {
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'universite': universite,
      'photoUrl': photoUrl,
      'modeActuel': modeActuel,
      'peutConvoyer': peutConvoyer,
      'peutEtreConvoye': peutEtreConvoye,
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  // ============================================================
  // USER MODEL -> FIRESTORE (MISE À JOUR)
  // ============================================================
  //
  // FIX: ne touche JAMAIS à createdAt. Avant, un appel à toMap()
  // pour une mise à jour partielle (ex : juste changer photoUrl)
  // sur un UserModel dont createdAt était null (non rechargé
  // depuis Firestore) écrasait silencieusement la vraie date de
  // création avec "maintenant".

  Map<String, dynamic> toMapForUpdate() {
    return {
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'universite': universite,
      'photoUrl': photoUrl,
      'modeActuel': modeActuel,
      'peutConvoyer': peutConvoyer,
      'peutEtreConvoye': peutEtreConvoye,
    };
  }

  // ============================================================
  // COMPATIBILITÉ : ancien nom de méthode
  // ============================================================
  //
  // Si du code existant appelle encore .toMap(), on le fait
  // pointer vers toMapForUpdate() (comportement sûr par défaut)
  // plutôt que de risquer d'écraser createdAt. Pour créer un
  // utilisateur, utilise explicitement toMapForCreate().
  Map<String, dynamic> toMap() => toMapForUpdate();
}
