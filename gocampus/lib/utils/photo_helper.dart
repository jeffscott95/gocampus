import 'dart:convert';

import 'package:flutter/material.dart';

// ============================================================
// PHOTO HELPER
// ============================================================
//
// Les photos sont maintenant stockées directement dans Firestore
// sous forme de chaîne Base64 (data URI), Firebase Storage
// n'étant pas disponible sans passer au forfait payant Blaze.
//
// Cette fonction centralise la conversion en ImageProvider, pour
// éviter de dupliquer la logique de décodage dans chaque écran.
// Elle gère aussi la compatibilité avec d'éventuelles anciennes
// données stockées comme une URL réseau classique.

ImageProvider? buildPhotoProvider(String? photoData) {
  if (photoData == null) {
    return null;
  }

  final String valeur = photoData.trim();

  if (valeur.isEmpty) {
    return null;
  }

  try {
    if (valeur.startsWith('data:image')) {
      final String base64Str = valeur.split(',').last;
      return MemoryImage(base64Decode(base64Str));
    }

    // Compatibilité : si jamais une ancienne URL Firebase Storage
    // traîne encore dans les données existantes.
    if (valeur.startsWith('http://') || valeur.startsWith('https://')) {
      return NetworkImage(valeur);
    }

    // Sinon on suppose que c'est du Base64 brut sans préfixe data:.
    return MemoryImage(base64Decode(valeur));
  } catch (_) {
    // Donnée corrompue ou illisible : on affiche l'icône par
    // défaut plutôt que de planter l'écran.
    return null;
  }
}
