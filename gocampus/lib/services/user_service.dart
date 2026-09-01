import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart';

import '../models/user_model.dart';

class UserService {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth =
      FirebaseAuth.instance;

  final FirebaseStorage _storage =
      FirebaseStorage.instance;

  // ============================================================
  // COLLECTION USERS
  // ============================================================

  CollectionReference<Map<String, dynamic>> get _users =>
      _firestore.collection('users');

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
  // UPLOAD PHOTO DE PROFIL
  // ============================================================

  Future<String> uploadProfilePhoto(
    File imageFile,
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
      // NOM UNIQUE DU FICHIER
      // --------------------------------------------------------

      final fileName =
          'profile_$uid.jpg';

      // --------------------------------------------------------
      // REFERENCE FIREBASE STORAGE
      // --------------------------------------------------------

      final Reference storageRef =
          _storage
              .ref()
              .child('profile_photos')
              .child(uid)
              .child(fileName);

      // --------------------------------------------------------
      // METADATA
      // --------------------------------------------------------

      final metadata =
          SettableMetadata(
        contentType: 'image/jpeg',
        cacheControl:
            'no-cache',
      );

      // --------------------------------------------------------
      // UPLOAD
      // --------------------------------------------------------

      final UploadTask uploadTask =
          storageRef.putFile(
        imageFile,
        metadata,
      );

      // On attend réellement la fin
      // de l'envoi avant de demander
      // l'URL.
      final TaskSnapshot snapshot =
          await uploadTask;

      if (snapshot.state !=
          TaskState.success) {
        throw Exception(
          'L\'envoi de la photo a échoué.',
        );
      }

      // --------------------------------------------------------
      // RECUPERER L'URL
      // --------------------------------------------------------

      final String downloadUrl =
          await storageRef
              .getDownloadURL();

      // --------------------------------------------------------
      // METTRE A JOUR FIRESTORE
      // --------------------------------------------------------

      await _users.doc(uid).update({
        'photoUrl': downloadUrl,
      });

      // --------------------------------------------------------
      // METTRE AUSSI A JOUR FIREBASE AUTH
      // --------------------------------------------------------

      await user.updatePhotoURL(
        downloadUrl,
      );

      return downloadUrl;
    } on FirebaseException catch (e) {
      throw Exception(
        'Firebase Storage (${e.code}) : '
        '${e.message ?? 'Erreur inconnue.'}',
      );
    } catch (e) {
      throw Exception(
        'Erreur lors de l\'upload de la photo : $e',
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
      final Reference storageRef =
          _storage
              .ref()
              .child('profile_photos')
              .child(uid)
              .child('profile_$uid.jpg');

      // --------------------------------------------------------
      // VERIFIER SI LE FICHIER EXISTE
      // --------------------------------------------------------

      try {
        await storageRef.getMetadata();

        // Le fichier existe donc on le supprime.
        await storageRef.delete();
      } on FirebaseException catch (e) {
        if (e.code != 'object-not-found') {
          rethrow;
        }

        // Le fichier n'existe pas.
        // Ce n'est pas une erreur bloquante.
      }

      // --------------------------------------------------------
      // FIRESTORE
      // --------------------------------------------------------

      await _users.doc(uid).update({
        'photoUrl': '',
      });

      // --------------------------------------------------------
      // FIREBASE AUTH
      // --------------------------------------------------------

      await user.updatePhotoURL(null);
    } on FirebaseException catch (e) {
      throw Exception(
        'Firebase Storage (${e.code}) : '
        '${e.message ?? 'Erreur inconnue.'}',
      );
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