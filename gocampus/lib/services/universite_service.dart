import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/universite_model.dart';

class UniversiteService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>>
      get _universites =>
          _firestore.collection('universites');

  // ==========================================================
  // RÉCUPÉRER TOUTES LES UNIVERSITÉS
  // ==========================================================

  Stream<List<UniversiteModel>> universitesStream() {
    return _universites
        .where('actif', isEqualTo: true)
        .orderBy('nom')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(
                (doc) =>
                    UniversiteModel.fromFirestore(doc),
              )
              .toList(),
        );
  }

  // ==========================================================
  // RÉCUPÉRER UNE UNIVERSITÉ
  // ==========================================================

  Future<UniversiteModel?> getUniversite(
    String id,
  ) async {
    final doc = await _universites.doc(id).get();

    if (!doc.exists) {
      return null;
    }

    return UniversiteModel.fromFirestore(doc);
  }

  // ==========================================================
  // AJOUTER UNE UNIVERSITÉ
  // ==========================================================

  Future<String> ajouterUniversite({
    required String nom,
    required String ville,
  }) async {
    final nomPropre = nom.trim();
    final villePropre = ville.trim();

    if (nomPropre.isEmpty) {
      throw Exception(
        'Le nom de l’université est obligatoire.',
      );
    }

    if (villePropre.isEmpty) {
      throw Exception(
        'La ville de l’université est obligatoire.',
      );
    }

    // Vérifier si elle existe déjà
    final recherche = await _universites
        .where('nom', isEqualTo: nomPropre)
        .limit(1)
        .get();

    if (recherche.docs.isNotEmpty) {
      throw Exception(
        'Cette université existe déjà.',
      );
    }

    final doc = await _universites.add({
      'nom': nomPropre,
      'ville': villePropre,
      'actif': true,
      'dateCreation':
          FieldValue.serverTimestamp(),
      'dateModification':
          FieldValue.serverTimestamp(),
    });

    return doc.id;
  }

  // ==========================================================
  // MODIFIER UNE UNIVERSITÉ
  // ==========================================================

  Future<void> modifierUniversite({
    required String id,
    required String nom,
    required String ville,
  }) async {
    final nomPropre = nom.trim();
    final villePropre = ville.trim();

    if (nomPropre.isEmpty) {
      throw Exception(
        'Le nom de l’université est obligatoire.',
      );
    }

    if (villePropre.isEmpty) {
      throw Exception(
        'La ville de l’université est obligatoire.',
      );
    }

    await _universites.doc(id).update({
      'nom': nomPropre,
      'ville': villePropre,
      'dateModification':
          FieldValue.serverTimestamp(),
    });
  }

  // ==========================================================
  // ACTIVER / DÉSACTIVER
  // ==========================================================

  Future<void> changerStatut(
    String id,
    bool actif,
  ) async {
    await _universites.doc(id).update({
      'actif': actif,
      'dateModification':
          FieldValue.serverTimestamp(),
    });
  }

  // ==========================================================
  // SUPPRIMER
  // ==========================================================

  Future<void> supprimerUniversite(
    String id,
  ) async {
    await _universites.doc(id).delete();
  }
}