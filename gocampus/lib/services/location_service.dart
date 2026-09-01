import 'package:geolocator/geolocator.dart';

class LocationService {
  // ============================================================
  // VÉRIFIER ET DEMANDER LES PERMISSIONS
  // ============================================================

  static Future<bool> verifierPermission() async {
    // Vérifier si le GPS est activé
    final serviceActive =
        await Geolocator.isLocationServiceEnabled();

    if (!serviceActive) {
      return false;
    }

    // Vérifier la permission actuelle
    LocationPermission permission =
        await Geolocator.checkPermission();

    // Demander la permission si elle n'est pas encore accordée
    if (permission == LocationPermission.denied) {
      permission =
          await Geolocator.requestPermission();
    }

    // Permission refusée définitivement
    if (permission ==
        LocationPermission.deniedForever) {
      return false;
    }

    // Permission refusée
    if (permission ==
        LocationPermission.denied) {
      return false;
    }

    return true;
  }

  // ============================================================
  // OBTENIR LA POSITION ACTUELLE
  // ============================================================

  static Future<Position?> obtenirPosition() async {
    try {
      final autorisee =
          await verifierPermission();

      if (!autorisee) {
        return null;
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
        ),
      );
    } catch (e) {
      return null;
    }
  }

  // ============================================================
  // OUVRIR LES PARAMÈTRES DE LOCALISATION
  // ============================================================

  static Future<void> ouvrirParametresLocalisation() async {
    await Geolocator.openLocationSettings();
  }

  // ============================================================
  // OUVRIR LES PARAMÈTRES DE L'APPLICATION
  // ============================================================

  static Future<void> ouvrirParametresApplication() async {
    await Geolocator.openAppSettings();
  }
}