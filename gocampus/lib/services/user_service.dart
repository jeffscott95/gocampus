import 'dart:convert';
import 'dart:typed_data';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:image_picker/image_picker.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  // ============================================================
  // COLLECTION USERS
  // ============================================================

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

  // ============================================================
  // LIMITE DE TAILLE (BASE64 DANS FIRESTORE)
  // ============================================================
  //
  // Firestore limite un document à 1 Mo. Le Base64 gonfle la
  // taille d'environ 33% par rapport à l'image brute. On se garde
  // une grosse marge de sécurité, d'autant que cette même image
  // est aussi copiée sur les trajets/réservations actifs.
  static const int _tailleMaxOctets = 350 * 1024; // ~350 Ko

  // ============================================================
  // UTILISATEUR ACTUEL
  // ============================================================

  User? get currentUser => _auth.currentUser;

  // ============================================================
  // RECUPERER LE PROFIL
  // ============================================================

  Future<UserModel?> getCurrentUser() async {
    final user = _auth.currentUser;

    if (user == null) {
      return null;
    }

    final document =
        await _users.doc(user.uid).get();

    if (!document.exists) {
      return null;
    }

    return UserModel.fromFirestore(document);
  }

  // ============================================================
  // CREER LE PROFIL
  // ============================================================

  Future<void> createUserProfile({
    required String uid,
    required String nom,
    required String email,
    required String telephone,
    required String universite,
  }) async {
    await _users.doc(uid).set({
      'nom': nom,
      'email': email,
      'telephone': telephone,
      'universite': universite,
      'photoUrl': '',
      'modeActuel': 'convoye',
      'peutConvoyer': true,
      'peutEtreConvoye': true,
      'createdAt':
          FieldValue.serverTimestamp(),
    });
  }

  // ============================================================
  // CHANGER DE MODE
  // ============================================================

  Future<void> changeMode(String mode) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Aucun utilisateur connecté.',
      );
    }

    if (mode != 'convoyeur' &&
        mode != 'convoye') {
      throw Exception(
        'Mode utilisateur invalide.',
      );
    }

    await _users.doc(user.uid).update({
      'modeActuel': mode,
    });
  }

  // ============================================================
  // UPLOAD PHOTO DE PROFIL (BASE64 DANS FIRESTORE)
  // ============================================================
  //
  // Firebase Storage nécessite le forfait payant Blaze, donc pas
  // utilisé ici. La photo est encodée en Base64 et stockée
  // directement dans le champ "photoUrl" du document utilisateur
  // sous forme de data URI (ex : "data:image/jpeg;base64,...").
  //
  // NOTE : contrairement à une URL, cette chaîne peut faire
  // plusieurs centaines de Ko. On NE met PLUS à jour
  // Firebase Auth (updatePhotoURL) avec cette valeur : ce champ
  // est prévu pour de courtes URLs, pas pour du Base64.

  Future<String> uploadProfilePhoto(
    XFile imageFile,
  ) async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Aucun utilisateur connecté.',
      );
    }

    final uid = user.uid;

    try {
      // --------------------------------------------------------
      // LIRE LES OCTETS
      // --------------------------------------------------------

      final Uint8List bytes =
          await imageFile.readAsBytes();

      if (bytes.lengthInBytes > _tailleMaxOctets) {
        throw Exception(
          'Photo trop volumineuse '
          '(${(bytes.lengthInBytes / 1024).round()} Ko). '
          'Choisis une photo plus légère '
          '(moins de ${_tailleMaxOctets ~/ 1024} Ko).',
        );
      }

      // --------------------------------------------------------
      // ENCODER EN BASE64
      // --------------------------------------------------------

      final String base64String = base64Encode(bytes);
      final String dataUri =
          'data:image/jpeg;base64,$base64String';

      // --------------------------------------------------------
      // METTRE A JOUR FIRESTORE
      // --------------------------------------------------------

      await _users.doc(uid).update({
        'photoUrl': dataUri,
      });

      // --------------------------------------------------------
      // PROPAGER VERS LES ACTIVITÉS ACTIVES
      // --------------------------------------------------------
      //
      // Sans ça, la photo n'est mise à jour QUE sur le profil.
      // Les trajets/réservations déjà créés gardent une COPIE
      // figée de l'ancienne photo (photoConducteur/photoConvoyee).
      //
      // ATTENTION (coût/performance) : chaque trajet/réservation
      // actif reçoit maintenant sa PROPRE copie de cette chaîne
      // Base64 (potentiellement ~100-300 Ko). Si beaucoup
      // d'utilisateurs ont un trajet ou une réservation active en
      // même temps, l'écran "Trajets disponibles" devra
      // télécharger cette quantité de données pour CHAQUE carte
      // affichée. C'est le compromis du choix "tout gratuit, tout
      // Firestore" — à surveiller si l'app grossit.

      await _propagerPhotoVersActivites(
        uid,
        dataUri,
      );

      return dataUri;
    } on FirebaseException catch (e) {
      throw Exception(
        'Erreur Firestore (${e.code}) : '
        '${e.message ?? 'Erreur inconnue.'}',
      );
    } catch (e) {
      throw Exception(
        e.toString().replaceFirst('Exception: ', ''),
      );
    }
  }

  // ============================================================
  // SUPPRIMER PHOTO DE PROFIL
  // ============================================================

  Future<void> deleteProfilePhoto() async {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception(
        'Aucun utilisateur connecté.',
      );
    }

    final uid = user.uid;

    try {
      // --------------------------------------------------------
      // FIRESTORE
      // --------------------------------------------------------

      await _users.doc(uid).update({
        'photoUrl': '',
      });

      // --------------------------------------------------------
      // PROPAGER LA SUPPRESSION AUSSI
      // --------------------------------------------------------

      await _propagerPhotoVersActivites(
        uid,
        '',
      );
    } on FirebaseException catch (e) {
      throw Exception(
        'Erreur Firestore (${e.code}) : '
        '${e.message ?? 'Erreur inconnue.'}',
      );
    }
  }

  // ============================================================
  // PROPAGER LA PHOTO VERS LES ACTIVITÉS ACTIVES
  // ============================================================
  //
  // - Côté convoyeur : met à jour "photoConducteur" sur son trajet
  //   actif (s'il en a un).
  // - Côté convoyé : met à jour "photoConvoyee" sur ses
  //   réservations actives (en_attente ou acceptee).
  //
  // Best-effort : si ça échoue, on ne bloque jamais l'utilisateur
  // — sa photo de PROFIL est déjà bien enregistrée, c'est le
  // principal.

  Future<void> _propagerPhotoVersActivites(
    String uid,
    String photoData,
  ) async {
    try {
      final batch = _firestore.batch();
      bool aUneEcriture = false;

      // ----------------------------------------------------------
      // TRAJET ACTIF (CONVOYEUR)
      // ----------------------------------------------------------

      final trajetsActifs = await _firestore
          .collection('trajets')
          .where('uidConducteur', isEqualTo: uid)
          .where('statut', isEqualTo: 'actif')
          .get();

      for (final doc in trajetsActifs.docs) {
        batch.update(doc.reference, {
          'photoConducteur': photoData,
        });
        aUneEcriture = true;
      }

      // ----------------------------------------------------------
      // RÉSERVATIONS ACTIVES (CONVOYÉ)
      // ----------------------------------------------------------

      final reservationsActives = await _firestore
          .collection('reservations')
          .where('convoyeeId', isEqualTo: uid)
          .where('statut', whereIn: ['en_attente', 'acceptee'])
          .get();

      for (final doc in reservationsActives.docs) {
        batch.update(doc.reference, {
          'photoConvoyee': photoData,
        });
        aUneEcriture = true;
      }

      if (aUneEcriture) {
        await batch.commit();
      }
    } catch (_) {
      // Non bloquant : la photo de profil est déjà à jour, la
      // propagation vers les activités actives est un bonus de
      // cohérence, pas une opération critique.
    }
  }

  // ============================================================
  // ECOUTER LE PROFIL EN TEMPS REEL
  // ============================================================

  Stream<UserModel?> currentUserStream() {
    final user = _auth.currentUser;

    if (user == null) {
      return Stream.value(null);
    }

    return _users
        .doc(user.uid)
        .snapshots()
        .map((snapshot) {
      if (!snapshot.exists) {
        return null;
      }

      return UserModel.fromFirestore(
        snapshot,
      );
    });
  }
}
