import 'package:flutter/material.dart';

import '../../models/trajet_model.dart';
import '../../services/reservation_service.dart';
import '../../utils/photo_helper.dart';

class ReservationScreen extends StatefulWidget {
  final TrajetModel trajet;

  const ReservationScreen({
    super.key,
    required this.trajet,
  });

  @override
  State<ReservationScreen> createState() => _ReservationScreenState();
}

class _ReservationScreenState extends State<ReservationScreen> {
  final ReservationService _reservationService = ReservationService();

  int _nombrePlaces = 1;
  bool _loading = false;

  // ============================================================
  // RÉSERVER
  // ============================================================

  Future<void> _reserver() async {
    if (_nombrePlaces > widget.trajet.placesDisponibles) {
      _message('Le nombre de places demandé est indisponible.');
      return;
    }

    setState(() {
      _loading = true;
    });

    try {
      await _reservationService.reserverTrajet(
        trajetId: widget.trajet.id,
        nombrePlaces: _nombrePlaces,
      );

      if (!mounted) return;

      _message(
        'Réservation effectuée avec succès !',
        success: true,
      );

      Navigator.pop(context, true);
    } catch (e, stackTrace) {
      debugPrint('====================================');
      debugPrint('ERREUR RESERVATION');
      debugPrint('====================================');
      debugPrint('Erreur : $e');
      debugPrint('StackTrace : $stackTrace');

      if (!mounted) return;

      _message(
        e.toString().replaceFirst('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
        });
      }
    }
  }

  // ============================================================
  // MESSAGE (SNACKBAR)
  // ============================================================

  void _message(
    String message, {
    bool success = false,
  }) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: success ? Colors.green : Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ============================================================
  // INTERFACE
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final double montant = widget.trajet.prix * _nombrePlaces;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Réserver le trajet'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // ======================================================
          // TRAJET
          // ======================================================
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Votre trajet',
                    style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Icon(
                        Icons.my_location,
                        color: colors.primary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.trajet.depart,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Icon(
                        Icons.location_on,
                        color: colors.tertiary,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          widget.trajet.destination,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 15),

          // ======================================================
          // CONDUCTEUR
          // ======================================================
          Card(
            child: ListTile(
              // FIX: buildPhotoProvider() gère le Base64 stocké
              // dans Firestore (au lieu d'Image.network(), qui
              // s'attendait à une vraie URL réseau et échouait
              // silencieusement sur une chaîne Base64).
              leading: Builder(
                builder: (context) {
                  final ImageProvider? photoProvider =
                      buildPhotoProvider(
                    widget.trajet.photoConducteur,
                  );

                  return CircleAvatar(
                    backgroundImage: photoProvider,
                    child: photoProvider == null
                        ? const Icon(Icons.person)
                        : null,
                  );
                },
              ),
              title: Text(
                widget.trajet.nomConducteur,
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                ),
              ),
              subtitle: Text(widget.trajet.descriptionVehicule),
            ),
          ),

          const SizedBox(height: 15),

          // ======================================================
          // DATE / HEURE
          // ======================================================
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Expanded(
                    child: _info(
                      context,
                      Icons.calendar_month,
                      '${widget.trajet.dateDepart.day.toString().padLeft(2, '0')}/'
                      '${widget.trajet.dateDepart.month.toString().padLeft(2, '0')}/'
                      '${widget.trajet.dateDepart.year}',
                    ),
                  ),
                  Expanded(
                    child: _info(
                      context,
                      Icons.access_time,
                      widget.trajet.heureDepart,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // ======================================================
          // NOMBRE DE PLACES
          // ======================================================
          Text(
            'Nombre de places',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
          ),

          const SizedBox(height: 10),

          Card(
            child: Row(
              children: [
                IconButton(
                  onPressed: _nombrePlaces > 1
                      ? () {
                          setState(() {
                            _nombrePlaces--;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.remove_circle_outline),
                ),
                Expanded(
                  child: Center(
                    child: Text(
                      '$_nombrePlaces',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: _nombrePlaces < widget.trajet.placesDisponibles
                      ? () {
                          setState(() {
                            _nombrePlaces++;
                          });
                        }
                      : null,
                  icon: const Icon(Icons.add_circle_outline),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          // ======================================================
          // PRIX
          // ======================================================
          Card(
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Row(
                children: [
                  Icon(
                    Icons.payments_outlined,
                    color: colors.primary,
                  ),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Montant total',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Text(
                    '${montant.toStringAsFixed(0)} FCFA',
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: colors.primary,
                    ),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 30),

          // ======================================================
          // BOUTON DE CONFIRMATION
          // ======================================================
          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: _loading ? null : _reserver,
              icon: _loading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.check_circle),
              label: Text(
                _loading ? 'RÉSERVATION...' : 'CONFIRMER LA RÉSERVATION',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // HELPER WIDGET INFORMATIONS (DANS LA CLASSE STATE)
  // ============================================================

  Widget _info(
    BuildContext context,
    IconData icon,
    String text,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          color: colors.primary,
          size: 20,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }
}
