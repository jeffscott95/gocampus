
import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../models/trajet_model.dart';
import '../../models/reservation_model.dart';

import '../../services/trajet_service.dart';
import '../../services/reservation_service.dart';
import '../../utils/photo_helper.dart';

import 'publier_trajet_screen.dart';

class Mode1Convoyeur extends StatefulWidget {
  final UserModel user;

  const Mode1Convoyeur({
    super.key,
    required this.user,
  });

  @override
  State<Mode1Convoyeur> createState() => _Mode1ConvoyeurState();
}

class _Mode1ConvoyeurState extends State<Mode1Convoyeur> {
  final TrajetService _trajetService = TrajetService();
  final ReservationService _reservationService = ReservationService();

  bool _estDisponible = true;
  String? _reservationEnCours;

  // ============================================================
  // MESSAGE
  // ============================================================

  void _message(
    String message, {
    bool success = false,
  }) {
    if (!mounted) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Row(
            children: [
              Icon(
                success
                    ? Icons.check_circle_rounded
                    : Icons.error_outline_rounded,
                color: Colors.white,
                size: 21,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  message,
                  style: const TextStyle(
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          backgroundColor: success
              ? Colors.green.shade600
              : Colors.red.shade600,
          behavior: SnackBarBehavior.floating,
          margin: const EdgeInsets.all(16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
  }

  // ============================================================
  // ACCEPTER
  // ============================================================

  Future<void> _accepterReservation(
    ReservationModel reservation,
  ) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Accepter la demande ?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Voulez-vous accepter la demande de '
            '${reservation.nomConvoyee.isEmpty ? "ce convoyé" : reservation.nomConvoyee} ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('ANNULER'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('ACCEPTER'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) return;

    setState(() {
      _reservationEnCours = reservation.id;
    });

    try {
      await _reservationService.validerReservation(
        reservation.id,
      );

      _message(
        'Demande acceptée avec succès.',
        success: true,
      );
    } catch (e) {
      _message(
        e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _reservationEnCours = null;
        });
      }
    }
  }

  // ============================================================
  // REJETER
  // ============================================================

  Future<void> _rejeterReservation(
    ReservationModel reservation,
  ) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Rejeter la demande ?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: Text(
            'Voulez-vous rejeter la demande de '
            '${reservation.nomConvoyee.isEmpty ? "ce convoyé" : reservation.nomConvoyee} ?',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('ANNULER'),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('REJETER'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) return;

    setState(() {
      _reservationEnCours = reservation.id;
    });

    try {
      await _reservationService.rejeterReservation(
        reservation.id,
      );

      _message(
        'Demande rejetée.',
        success: true,
      );
    } catch (e) {
      _message(
        e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _reservationEnCours = null;
        });
      }
    }
  }

  // ============================================================
  // TERMINER TRAJET
  // ============================================================

  Future<void> _terminerTrajet(
    TrajetModel trajet,
  ) async {
    final confirmation = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: const Text(
            'Terminer le trajet ?',
            style: TextStyle(
              fontWeight: FontWeight.bold,
            ),
          ),
          content: const Text(
            'Voulez-vous confirmer votre arrivée à destination ?\n\n'
            'Le trajet ne sera plus considéré comme actif.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(false);
              },
              child: const Text('ANNULER'),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop(true);
              },
              child: const Text('TERMINER'),
            ),
          ],
        );
      },
    );

    if (confirmation != true) return;

    try {
      await _trajetService.terminerTrajet(trajet.id);

      _message(
        'Trajet terminé avec succès.',
        success: true,
      );
    } catch (e) {
      _message(
        e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
      );
    }
  }

  // ============================================================
  // PUBLICATION
  // ============================================================

  void _ouvrirPublicationTrajet() {
    if (!_estDisponible) {
      _message(
        'Vous êtes actuellement indisponible.',
      );
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => PublierTrajetScreen(
          user: widget.user,
        ),
      ),
    );
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          110,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildHeader(context),

            const SizedBox(height: 22),

            _buildAvailability(context),

            const SizedBox(height: 18),

            _buildPublishButton(context),

            const SizedBox(height: 30),

            _sectionTitle(
              context,
              icon: Icons.route_rounded,
              title: 'Mon trajet en cours',
              subtitle: 'Gérez votre trajet et vos passagers',
            ),

            const SizedBox(height: 14),

            StreamBuilder<TrajetModel?>(
              stream: _trajetService.getMonTrajetActif(),
              builder: (context, snapshot) {
                if (snapshot.connectionState ==
                    ConnectionState.waiting) {
                  return _loadingCard(context);
                }

                if (snapshot.hasError) {
                  return _emptyCard(
                    context,
                    icon: Icons.error_outline_rounded,
                    title: 'Impossible de charger le trajet',
                    subtitle:
                        'Une erreur est survenue lors de la récupération de vos données.',
                    isError: true,
                  );
                }

                final trajet = snapshot.data;

                if (trajet == null) {
                  return _emptyCard(
                    context,
                    icon: Icons.route_outlined,
                    title: 'Aucun trajet en cours',
                    subtitle:
                        'Votre trajet actif apparaîtra ici après sa publication.',
                  );
                }

                return _trajetEnCours(
                  context,
                  trajet,
                );
              },
            ),

            const SizedBox(height: 28),

            _sectionTitle(
              context,
              icon: Icons.lightbulb_outline_rounded,
              title: 'Conseils',
              subtitle: 'Quelques recommandations pour vos trajets',
            ),

            const SizedBox(height: 14),

            _infoCard(
              context,
              icon: Icons.access_time_rounded,
              title: 'Respectez les horaires',
              text:
                  'Indiquez une heure de départ précise afin de faciliter la formation des convois.',
            ),

            const SizedBox(height: 10),

            _infoCard(
              context,
              icon: Icons.location_on_outlined,
              title: 'Précisez votre itinéraire',
              text:
                  'Indiquez clairement votre point de départ et votre destination.',
            ),

            const SizedBox(height: 10),

            _infoCard(
              context,
              icon: Icons.people_outline_rounded,
              title: 'Gérez vos demandes',
              text:
                  'Consultez les demandes et acceptez uniquement les personnes que vous pouvez réellement transporter.',
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Container(
          width: 54,
          height: 54,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                colors.primary,
                colors.primary.withOpacity(0.72),
              ],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(17),
            boxShadow: [
              BoxShadow(
                color: colors.primary.withOpacity(0.20),
                blurRadius: 15,
                offset: const Offset(0, 7),
              ),
            ],
          ),
          child: const Icon(
            Icons.directions_car_rounded,
            color: Colors.white,
            size: 28,
          ),
        ),

        const SizedBox(width: 14),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour ${widget.user.nom} 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 23,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.4,
                ),
              ),

              const SizedBox(height: 5),

              Text(
                'Mode convoyeur',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface.withOpacity(0.55),
                ),
              ),
            ],
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 9,
            vertical: 7,
          ),
          decoration: BoxDecoration(
            color: colors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            Icons.directions_car_filled_rounded,
            size: 19,
            color: colors.primary,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // DISPONIBILITÉ
  // ============================================================

  Widget _buildAvailability(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    final Color statusColor =
        _estDisponible ? colors.tertiary : Colors.red;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: statusColor.withOpacity(0.07),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: statusColor.withOpacity(0.14),
        ),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 250),
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: statusColor.withOpacity(0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(
              _estDisponible
                  ? Icons.check_circle_rounded
                  : Icons.do_not_disturb_on_rounded,
              color: statusColor,
              size: 25,
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _estDisponible
                      ? 'Vous êtes disponible'
                      : 'Vous êtes indisponible',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w800,
                    color: statusColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _estDisponible
                      ? 'Vous pouvez proposer un nouveau trajet.'
                      : 'La publication de trajet est désactivée.',
                  maxLines: 2,
                  style: TextStyle(
                    fontSize: 11.5,
                    height: 1.35,
                    color: colors.onSurface.withOpacity(0.55),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          Switch.adaptive(
            value: _estDisponible,
            activeColor: colors.tertiary,
            onChanged: (value) {
              setState(() {
                _estDisponible = value;
              });
            },
          ),
        ],
      ),
    );
  }

  // ============================================================
  // BOUTON PUBLIER
  // ============================================================

  Widget _buildPublishButton(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return SizedBox(
      width: double.infinity,
      height: 56,
      child: FilledButton.icon(
        onPressed: _estDisponible ? _ouvrirPublicationTrajet : null,
        icon: const Icon(
          Icons.add_road_rounded,
          size: 22,
        ),
        label: const Text(
          'PROPOSER UN TRAJET',
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.3,
          ),
        ),
        style: FilledButton.styleFrom(
          // 🟠 Orange de ton AppTheme
          backgroundColor: colors.secondary,
          foregroundColor: Colors.white,

          disabledBackgroundColor:
              colors.onSurface.withOpacity(0.08),
          disabledForegroundColor:
              colors.onSurface.withOpacity(0.35),

          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
      ),
    );
  }

  // ============================================================
  // TRAJET EN COURS
  // ============================================================

  Widget _trajetEnCours(
    BuildContext context,
    TrajetModel trajet,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: colors.primary.withOpacity(0.13),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.035),
            blurRadius: 20,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ------------------------------------------------------
          // STATUT
          // ------------------------------------------------------

          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: const [
                    Icon(
                      Icons.circle,
                      color: Colors.green,
                      size: 8,
                    ),
                    SizedBox(width: 6),
                    Text(
                      'TRAJET ACTIF',
                      style: TextStyle(
                        color: Colors.green,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),

              const Spacer(),

              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(
                  _iconeTransport(
                    trajet.modeDeplacement,
                  ),
                  color: colors.primary,
                  size: 21,
                ),
              ),
            ],
          ),

          const SizedBox(height: 20),

          // ------------------------------------------------------
          // ITINÉRAIRE
          // ------------------------------------------------------

          _routeItem(
            context,
            icon: Icons.my_location_rounded,
            color: colors.primary,
            title: 'Départ',
            value: trajet.depart,
          ),

          Padding(
            padding: const EdgeInsets.only(
              left: 9,
              top: 4,
              bottom: 4,
            ),
            child: Container(
              width: 1.5,
              height: 15,
              color: colors.onSurface.withOpacity(0.12),
            ),
          ),

          _routeItem(
            context,
            icon: Icons.location_on_rounded,
            color: colors.tertiary,
            title: 'Destination',
            value: trajet.destination,
          ),

          const SizedBox(height: 18),

          Container(
            height: 1,
            color: colors.onSurface.withOpacity(0.07),
          ),

          const SizedBox(height: 14),

          // ------------------------------------------------------
          // DATE / HEURE
          // ------------------------------------------------------

          Row(
            children: [
              Expanded(
                child: _trajetInfo(
                  context,
                  Icons.calendar_today_outlined,
                  _formatDate(trajet.dateDepart),
                ),
              ),
              Container(
                width: 1,
                height: 20,
                color: colors.onSurface.withOpacity(0.08),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _trajetInfo(
                  context,
                  Icons.access_time_rounded,
                  trajet.heureDepart,
                ),
              ),
            ],
          ),

          const SizedBox(height: 22),

          // ------------------------------------------------------
          // DEMANDES
          // ------------------------------------------------------

          _titreSection(
            context,
            icon: Icons.notifications_active_outlined,
            title: 'Demandes de réservation',
          ),

          const SizedBox(height: 11),

          StreamBuilder<List<ReservationModel>>(
            stream: _reservationService.getDemandesTrajet(
              trajet.id,
            ),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return _smallLoader();
              }

              if (snapshot.hasError) {
                return _errorText(
                  'ERREUR FIREBASE : ${snapshot.error}',
                );
              }

              final demandes = (snapshot.data ?? [])
                  .where(
                    (reservation) =>
                        reservation.statut == 'en_attente',
                  )
                  .toList();

              if (demandes.isEmpty) {
                return _emptyRequestCard(context);
              }

              return Column(
                // FIX: clé unique par carte. Sans elle, quand une
                // demande change de statut (acceptée/rejetée) ou
                // que la liste se réordonne suite à une mise à jour
                // Firestore en temps réel, Flutter peut réutiliser
                // le mauvais widget pendant la transition — ce qui
                // déclenche "Cannot hit test a render box that has
                // never been laid out" si ça arrive pendant un tap.
                children: demandes.map(
                  (reservation) {
                    return _demandeCard(
                      context,
                      reservation,
                      key: ValueKey(reservation.id),
                    );
                  },
                ).toList(),
              );
            },
          ),

          const SizedBox(height: 23),

          // ------------------------------------------------------
          // CONVOYÉS CONFIRMÉS
          // ------------------------------------------------------

          _titreSection(
            context,
            icon: Icons.people_alt_outlined,
            title: 'Convoyé(s) confirmé(s)',
          ),

          const SizedBox(height: 11),

          StreamBuilder<List<ReservationModel>>(
            stream: _reservationService
                .getReservationsValidees(trajet.id),
            builder: (context, snapshot) {
              if (snapshot.connectionState ==
                  ConnectionState.waiting) {
                return _smallLoader();
              }

              if (snapshot.hasError) {
                return _errorText(
                  'ERREUR FIREBASE : ${snapshot.error}',
                );
              }

              final reservations = snapshot.data ?? [];

              if (reservations.isEmpty) {
                return _emptyConfirmedCard(context);
              }

              return Column(
                // FIX: même raison que ci-dessus.
                children: reservations.map(
                  (reservation) {
                    return _convoyeeCard(
                      context,
                      reservation,
                      key: ValueKey(reservation.id),
                    );
                  },
                ).toList(),
              );
            },
          ),

          const SizedBox(height: 18),

          // ------------------------------------------------------
          // PLACES
          // ------------------------------------------------------

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.055),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: colors.primary.withOpacity(0.10),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    Icons.event_seat_outlined,
                    color: colors.primary,
                    size: 20,
                  ),
                ),

                const SizedBox(width: 11),

                Expanded(
                  child: Column(
                    crossAxisAlignment:
                        CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Places disponibles',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        '${trajet.placesDisponibles} sur ${trajet.placesTotales}',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: colors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 18),

          // ------------------------------------------------------
          // TERMINER
          // ------------------------------------------------------

          SizedBox(
            width: double.infinity,
            height: 52,
            child: FilledButton.icon(
              onPressed: () {
                _terminerTrajet(trajet);
              },
              icon: const Icon(
                Icons.flag_rounded,
                size: 20,
              ),
              label: const Text(
                'TERMINER LE TRAJET',
                style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
              style: FilledButton.styleFrom(
                backgroundColor: Colors.orange,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARTE DEMANDE
  // ============================================================

  Widget _demandeCard(
    BuildContext context,
    ReservationModel reservation, {
    Key? key,
  }) {
    final colors = Theme.of(context).colorScheme;

    final bool chargement =
        _reservationEnCours == reservation.id;

    return Container(
      key: key,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.025),
        borderRadius: BorderRadius.circular(17),
        border: Border.all(
          color: colors.primary.withOpacity(0.09),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Builder(
                builder: (context) {
                  final ImageProvider? photoProvider =
                      buildPhotoProvider(
                    reservation.photoConvoyee,
                  );

                  return CircleAvatar(
                    radius: 25,
                    backgroundColor:
                        colors.primary.withOpacity(0.10),
                    backgroundImage: photoProvider,
                    child: photoProvider == null
                        ? Icon(
                            Icons.person_rounded,
                            color: colors.primary,
                          )
                        : null,
                  );
                },
              ),

              const SizedBox(width: 11),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Text(
                      reservation.nomConvoyee.isEmpty
                          ? 'Convoyé'
                          : reservation.nomConvoyee,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      '${reservation.nombrePlaces} place(s)',
                      style: TextStyle(
                        fontSize: 11,
                        color:
                            colors.onSurface.withOpacity(0.55),
                      ),
                    ),

                    if (reservation
                        .telephoneConvoyee
                        .isNotEmpty)
                      Padding(
                        padding:
                            const EdgeInsets.only(top: 3),
                        child: Text(
                          reservation.telephoneConvoyee,
                          style: TextStyle(
                            fontSize: 10.5,
                            color: colors.onSurface
                                .withOpacity(0.48),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.09),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'EN ATTENTE',
                  style: TextStyle(
                    color: Colors.orange,
                    fontSize: 8.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  '${reservation.depart}  →  ${reservation.destination}',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),

                const SizedBox(height: 6),

                Row(
                  children: [
                    Icon(
                      Icons.access_time_rounded,
                      size: 13,
                      color:
                          colors.onSurface.withOpacity(0.50),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      reservation.heureDepart,
                      style: TextStyle(
                        fontSize: 10.5,
                        color:
                            colors.onSurface.withOpacity(0.55),
                      ),
                    ),
                    const Spacer(),
                    Icon(
                      Icons.payments_outlined,
                      size: 13,
                      color:
                          colors.onSurface.withOpacity(0.50),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${reservation.montant.toStringAsFixed(0)} F',
                      style: TextStyle(
                        fontSize: 10.5,
                        color:
                            colors.onSurface.withOpacity(0.55),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(height: 11),

          if (chargement)
            const Padding(
              padding: EdgeInsets.all(10),
              child: SizedBox(
                width: 23,
                height: 23,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                ),
              ),
            )
          else
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      _rejeterReservation(
                        reservation,
                      );
                    },
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.red,
                      side: BorderSide(
                        color: Colors.red.withOpacity(0.65),
                      ),
                      minimumSize:
                          const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'REJETER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),

                const SizedBox(width: 9),

                Expanded(
                  child: FilledButton(
                    onPressed: () {
                      _accepterReservation(
                        reservation,
                      );
                    },
                    style: FilledButton.styleFrom(
                      minimumSize:
                          const Size.fromHeight(44),
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'ACCEPTER',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  // ============================================================
  // CONVOYÉ CONFIRMÉ
  // ============================================================

  Widget _convoyeeCard(
    BuildContext context,
    ReservationModel reservation, {
    Key? key,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      key: key,
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 9),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.025),
        borderRadius: BorderRadius.circular(15),
      ),
      child: Row(
        children: [
          Builder(
            builder: (context) {
              final ImageProvider? photoProvider =
                  buildPhotoProvider(
                reservation.photoConvoyee,
              );

              return CircleAvatar(
                radius: 23,
                backgroundColor:
                    colors.primary.withOpacity(0.10),
                backgroundImage: photoProvider,
                child: photoProvider == null
                    ? Icon(
                        Icons.person_rounded,
                        color: colors.primary,
                      )
                    : null,
              );
            },
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  reservation.nomConvoyee.isEmpty
                      ? 'Convoyé'
                      : reservation.nomConvoyee,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  '${reservation.nombrePlaces} place(s)',
                  style: TextStyle(
                    fontSize: 11,
                    color:
                        colors.onSurface.withOpacity(0.55),
                  ),
                ),

                const SizedBox(height: 3),

                const Text(
                  'Réservation confirmée',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Colors.green,
                    fontWeight: FontWeight.w600,
                  ),
                ),

                if (reservation
                    .telephoneConvoyee
                    .isNotEmpty)
                  Padding(
                    padding:
                        const EdgeInsets.only(top: 3),
                    child: Text(
                      reservation.telephoneConvoyee,
                      style: TextStyle(
                        fontSize: 10.5,
                        color:
                            colors.onSurface.withOpacity(0.48),
                      ),
                    ),
                  ),
              ],
            ),
          ),

          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: IconButton(
              padding: EdgeInsets.zero,
              onPressed: () {
                _message(
                  'Fonction d’appel à connecter avec url_launcher.',
                );
              },
              icon: Icon(
                Icons.phone_outlined,
                size: 18,
                color: colors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _sectionTitle(
    BuildContext context, {
    required IconData icon,
    required String title,
    String? subtitle,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: colors.primary.withOpacity(0.08),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            size: 20,
            color: colors.primary,
          ),
        ),

        const SizedBox(width: 11),

        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              if (subtitle != null) ...[
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 10.5,
                    color:
                        colors.onSurface.withOpacity(0.50),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // TITRE INTERNE
  // ============================================================

  Widget _titreSection(
    BuildContext context, {
    required IconData icon,
    required String title,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          color: colors.primary,
          size: 19,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            title,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // ROUTE
  // ============================================================

  Widget _routeItem(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String value,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(
            color: color.withOpacity(0.10),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            color: color,
            size: 16,
          ),
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color:
                      colors.onSurface.withOpacity(0.48),
                ),
              ),
              const SizedBox(height: 3),
              Text(
                value,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ============================================================
  // INFO TRAJET
  // ============================================================

  Widget _trajetInfo(
    BuildContext context,
    IconData icon,
    String texte,
  ) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Icon(
          icon,
          size: 15,
          color: colors.onSurface.withOpacity(0.50),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            texte,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11,
              color: colors.onSurface.withOpacity(0.68),
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // AUCUNE DEMANDE
  // ============================================================

  Widget _emptyRequestCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.035),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            color: colors.onSurface.withOpacity(0.40),
            size: 21,
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Aucune demande de réservation en attente.',
              style: TextStyle(
                fontSize: 11,
                color: colors.onSurface.withOpacity(0.58),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // AUCUN CONVOYÉ
  // ============================================================

  Widget _emptyConfirmedCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.onSurface.withOpacity(0.035),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Text(
        'Aucun convoyé confirmé pour le moment.',
        style: TextStyle(
          fontSize: 11,
          color: colors.onSurface.withOpacity(0.58),
        ),
      ),
    );
  }

  // ============================================================
  // CARTE VIDE
  // ============================================================

  Widget _emptyCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String subtitle,
    bool isError = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    final iconColor =
        isError ? Colors.red : colors.primary;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
        horizontal: 22,
        vertical: 32,
      ),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.onSurface.withOpacity(0.07),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
              color: iconColor.withOpacity(0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              size: 30,
              color: iconColor.withOpacity(0.75),
            ),
          ),

          const SizedBox(height: 14),

          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.4,
              color: colors.onSurface.withOpacity(0.52),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // LOADING
  // ============================================================

  Widget _loadingCard(BuildContext context) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(35),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.onSurface.withOpacity(0.07),
        ),
      ),
      child: const Center(
        child: CircularProgressIndicator(),
      ),
    );
  }

  Widget _smallLoader() {
    return const Padding(
      padding: EdgeInsets.all(15),
      child: Center(
        child: SizedBox(
          width: 22,
          height: 22,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
          ),
        ),
      ),
    );
  }

  // ============================================================
  // ERREUR
  // ============================================================

  Widget _errorText(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.06),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        message,
        style: const TextStyle(
          color: Colors.red,
          fontSize: 11,
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  // ============================================================
  // CONSEILS
  // ============================================================

  Widget _infoCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String text,
  }) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.primary.withOpacity(0.045),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: colors.primary.withOpacity(0.07),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 39,
            height: 39,
            decoration: BoxDecoration(
              color: colors.primary.withOpacity(0.09),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: colors.primary,
              size: 20,
            ),
          ),

          const SizedBox(width: 11),

          Expanded(
            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  text,
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.45,
                    color:
                        colors.onSurface.withOpacity(0.58),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // ICÔNE TRANSPORT
  // ============================================================

  IconData _iconeTransport(String mode) {
    switch (mode.toLowerCase()) {
      case 'moto':
        return Icons.two_wheeler;

      case 'autre':
        return Icons.directions_bus;

      case 'voiture':
      case 'car':
        return Icons.directions_car;

      default:
        return Icons.directions_car;
    }
  }

  // ============================================================
  // DATE
  // ============================================================

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }
}
