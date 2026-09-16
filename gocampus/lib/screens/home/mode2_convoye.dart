import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../models/trajet_model.dart';
import '../../models/reservation_model.dart';

import '../../services/trajet_service.dart';
import '../../services/reservation_service.dart';
import '../../utils/photo_helper.dart';

import '../trajets/reservation_screen.dart';

class Mode2Convoye extends StatefulWidget {
  final UserModel user;

  const Mode2Convoye({
    super.key,
    required this.user,
  });

  @override
  State<Mode2Convoye> createState() =>
      _Mode2ConvoyeState();
}

class _Mode2ConvoyeState
    extends State<Mode2Convoye> {

  // ============================================================
  // SERVICES
  // ============================================================

  final TrajetService _trajetService =
      TrajetService();

  final ReservationService
      _reservationService =
      ReservationService();

  // ============================================================
  // CONTRÔLEURS
  // ============================================================

  final TextEditingController
      _departController =
      TextEditingController();

  final TextEditingController
      _destinationController =
      TextEditingController();

  // ============================================================
  // VARIABLES
  // ============================================================

  String _typeTrajet = 'aller';

  bool _rechercheLancee = false;

  // FIX: on met le stream de recherche en cache au lieu de le
  // recréer à chaque build(). Avant, comme le Timer de synchro
  // (30s) déclenche un setState() sur tout le widget, une NOUVELLE
  // requête Firestore était relancée à chaque fois -> la liste de
  // résultats clignotait/rechargeait toutes les 30 secondes.
  Stream<List<TrajetModel>>? _streamTrajets;

  Timer? _timerSynchronisation;

  // ============================================================
  // UNIVERSITÉ
  // ============================================================

  String get _universite {
    return widget.user.universite
        .trim();
  }

  // ============================================================
  // INIT
  // ============================================================

  @override
  void initState() {
    super.initState();

    _mettreAJourChamps();

    _timerSynchronisation =
        Timer.periodic(
      const Duration(seconds: 30),
      (_) async {
        if (!mounted) {
          return;
        }

        await _synchroniserReservations();
      },
    );
  }

  // ============================================================
  // SYNCHRONISER RÉSERVATIONS
  // ============================================================

  Future<void>
      _synchroniserReservations() async {
    try {
      final reservations =
          await _reservationService
              .getMesReservations()
              .first;

      for (final reservation
          in reservations) {
        if (reservation.statut ==
            'acceptee') {
          await _reservationService
              .synchroniserReservationExpiree(
            reservation,
          );
        }
      }

      if (mounted) {
        setState(() {});
      }
    } catch (_) {
      // Ne bloque pas l'application.
    }
  }

  // ============================================================
  // CHAMPS
  // ============================================================

  void _mettreAJourChamps() {
    if (_typeTrajet == 'aller') {
      _departController.clear();

      _destinationController.text =
          _universite;
    } else {
      _departController.text =
          _universite;

      _destinationController.clear();
    }
  }

  // ============================================================
  // CHANGER TYPE
  // ============================================================

  void _changerTypeTrajet(
    String type,
  ) {
    if (_typeTrajet == type) {
      return;
    }

    setState(() {
      _typeTrajet = type;
      _rechercheLancee = false;
      _streamTrajets = null;

      _mettreAJourChamps();
    });
  }

  // ============================================================
  // RECHERCHER
  // ============================================================

  void _rechercherTrajet() {
    // FIX: on décale la perte de focus après la frame en cours
    // pour éviter que le changement de structure du sous-arbre
    // (carte vide -> loader -> liste de cartes) ne se produise
    // dans la même frame que la perte de focus du TextField.
    // C'est ce qui provoquait le crash
    // "'!semantics.parentDataDirty': is not true".
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        FocusScope.of(context).unfocus();
      }
    });

    final depart =
        _departController.text.trim();

    final destination =
        _destinationController.text.trim();

    if (_universite.isEmpty) {
      _message(
        'Votre université n’est pas renseignée dans votre profil.',
      );
      return;
    }

    if (depart.isEmpty) {
      _message(
        'Veuillez indiquer votre point de départ.',
      );
      return;
    }

    if (destination.isEmpty) {
      _message(
        'Veuillez indiquer votre destination.',
      );
      return;
    }

    if (depart.toLowerCase() ==
        destination.toLowerCase()) {
      _message(
        'Le départ et la destination doivent être différents.',
      );
      return;
    }

    setState(() {
      _rechercheLancee = true;

      // FIX: la recherche est créée UNE fois ici, au clic sur
      // le bouton, et réutilisée telle quelle par le StreamBuilder
      // (voir _buildTrajetsDisponibles). Elle ne sera plus
      // recréée à chaque rebuild du widget.
      _streamTrajets = _trajetService.rechercherTrajets(
        depart: depart,
        destination: destination,
      );
    });
  }

  // ============================================================
  // MESSAGE
  // ============================================================

  void _message(
    String message, {
    bool success = false,
  }) {
    if (!mounted) {
      return;
    }

    final colors =
        Theme.of(context).colorScheme;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          backgroundColor:
              success
                  ? colors.tertiary
                  : colors.error,
          behavior:
              SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(
            borderRadius:
                BorderRadius.circular(12),
          ),
        ),
      );
  }

  // ============================================================
  // ANNULER RÉSERVATION
  // ============================================================

  Future<void>
      _annulerReservation(
    ReservationModel reservation,
  ) async {

    final colors =
        Theme.of(context).colorScheme;

    final bool confirmer =
        await showDialog<bool>(
              context: context,
              builder:
                  (dialogContext) {

                return AlertDialog(
                  title: const Text(
                    'Annuler la réservation ?',
                  ),

                  content: Text(
                    reservation.statut ==
                            'acceptee'
                        ? 'Votre réservation est déjà acceptée. '
                          'Si vous l’annulez, la place sera remise '
                          'disponible pour le trajet.'
                        : 'Voulez-vous vraiment annuler '
                          'votre demande de réservation ?',
                  ),

                  actions: [

                    TextButton(
                      onPressed: () {
                        Navigator.of(
                          dialogContext,
                        ).pop(false);
                      },
                      child:
                          const Text('Non'),
                    ),

                    ElevatedButton(
                      onPressed: () {
                        Navigator.of(
                          dialogContext,
                        ).pop(true);
                      },
                      style:
                          ElevatedButton.styleFrom(
                        backgroundColor:
                            colors.error,
                        foregroundColor:
                            colors.onError,
                      ),
                      child:
                          const Text('Annuler'),
                    ),
                  ],
                );
              },
            ) ??
            false;

    if (!confirmer) {
      return;
    }

    try {
      await _reservationService
          .retirerReservation(
        reservation.id,
      );

      if (!mounted) {
        return;
      }

      _message(
        'Votre réservation a été annulée.',
        success: true,
      );
    } catch (e) {
      if (!mounted) {
        return;
      }

      _message(
        e.toString().replaceFirst(
              'Exception: ',
              '',
            ),
      );
    }
  }

  // ============================================================
  // OUVRIR RÉSERVATION
  // ============================================================

  void _ouvrirReservation(
    TrajetModel trajet,
  ) {
    if (trajet.placesDisponibles <= 0) {
      _message(
        'Ce trajet est complet.',
      );
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) =>
            ReservationScreen(
          trajet: trajet,
        ),
      ),
    );
  }

  // ============================================================
  // DISPOSE
  // ============================================================

  @override
  void dispose() {
    _timerSynchronisation?.cancel();

    _departController.dispose();

    _destinationController.dispose();

    super.dispose();
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(
    BuildContext context,
  ) {
    final theme =
        Theme.of(context);

    final colors =
        theme.colorScheme;

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        physics:
            const BouncingScrollPhysics(),

        padding:
            const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          100,
        ),

        child: Column(
          crossAxisAlignment:
              CrossAxisAlignment.start,

          children: [

            // ==================================================
            // EN-TÊTE
            // ==================================================

            Text(
              'Bonjour ${widget.user.nom} 👋',
              style:
                  theme.textTheme.headlineSmall
                      ?.copyWith(
                fontWeight:
                    FontWeight.w800,
                color:
                    colors.onSurface,
              ),
            ),

            const SizedBox(height: 7),

            Text(
              'Trouvez un convoyeur pour votre trajet.',
              style:
                  theme.textTheme.bodyMedium
                      ?.copyWith(
                color: colors.onSurface
                    .withOpacity(0.60),
              ),
            ),

            const SizedBox(height: 25),

            // ==================================================
            // TYPE TRAJET
            // ==================================================

            Text(
              'Type de trajet',
              style:
                  theme.textTheme.titleSmall
                      ?.copyWith(
                fontWeight:
                    FontWeight.bold,
                color:
                    colors.onSurface,
              ),
            ),

            const SizedBox(height: 10),

            Row(
              children: [

                Expanded(
                  child: _typeButton(
                    context,
                    type: 'aller',
                    icon:
                        Icons.arrow_forward_rounded,
                    title: 'ALLER',
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: _typeButton(
                    context,
                    type: 'retour',
                    icon:
                        Icons.arrow_back_rounded,
                    title: 'RETOUR',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 25),

            // ==================================================
            // DÉPART
            // ==================================================

            _locationField(
              context,

              icon:
                  Icons.my_location_rounded,

              color:
                  colors.primary,

              title:
                  'Point de départ',

              controller:
                  _departController,

              enabled:
                  _typeTrajet == 'aller',

              hint:
                  _typeTrajet == 'aller'
                      ? 'Ex : Adidogomé'
                      : 'Votre université',
            ),

            const SizedBox(height: 12),

            // ==================================================
            // DESTINATION
            // ==================================================

            _locationField(
              context,

              icon:
                  Icons.location_on_rounded,

              color:
                  colors.tertiary,

              title:
                  'Destination',

              controller:
                  _destinationController,

              enabled:
                  _typeTrajet == 'retour',

              hint:
                  _typeTrajet == 'retour'
                      ? 'Ex : Adidogomé'
                      : 'Votre université',
            ),

            const SizedBox(height: 12),

            // ==================================================
            // UNIVERSITÉ
            // ==================================================

            Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration:
                  BoxDecoration(
                color: colors.primary
                    .withOpacity(0.06),

                borderRadius:
                    BorderRadius.circular(12),

                border:
                    Border.all(
                  color: colors.primary
                      .withOpacity(0.10),
                ),
              ),

              child: Row(
                children: [

                  Icon(
                    Icons.school_outlined,
                    color:
                        colors.primary,
                    size: 20,
                  ),

                  const SizedBox(width: 10),

                  Expanded(
                    child: Text(
                      _universite.isEmpty
                          ? 'Université non renseignée'
                          : 'Votre université : $_universite',

                      style: theme
                          .textTheme.bodySmall
                          ?.copyWith(
                        color: colors
                            .onSurface
                            .withOpacity(0.70),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 20),

            // ==================================================
            // BOUTON RECHERCHE
            // ==================================================

            SizedBox(
  width: double.infinity,
  height: 54,
  child: ElevatedButton.icon(
    onPressed: _rechercherTrajet,

    icon: const Icon(
      Icons.search_rounded,
      color: Colors.white,
    ),

    label: const Text(
      'RECHERCHER UN TRAJET',
      style: TextStyle(
        fontSize: 15,
        fontWeight: FontWeight.bold,
        color: Colors.white,
      ),
    ),

    style: ElevatedButton.styleFrom(
      backgroundColor: const Color(0xFFFF6500), // 🟠 Orange AppTheme
      foregroundColor: Colors.white,

      elevation: 0,

      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(15),
      ),
    ),
  ),
),

const SizedBox(height: 30),
            // ==================================================
            // TRAJETS DISPONIBLES
            // ==================================================

            Text(
              'Trajets disponibles',
              style:
                  theme.textTheme.titleLarge
                      ?.copyWith(
                fontWeight:
                    FontWeight.w800,
                color:
                    colors.onSurface,
              ),
            ),

            const SizedBox(height: 12),

            if (!_rechercheLancee)

              _emptyCard(
                context,
                icon:
                    Icons.search_rounded,
                title:
                    'Recherchez un trajet',
                subtitle:
                    'Choisissez ALLER ou RETOUR puis '
                    'indiquez votre trajet.',
              )

            else

              _buildTrajetsDisponibles(),

            const SizedBox(height: 30),

            // ==================================================
            // MES RÉSERVATIONS
            // ==================================================

            Text(
              'Mes réservations',
              style:
                  theme.textTheme.titleLarge
                      ?.copyWith(
                fontWeight:
                    FontWeight.w800,
                color:
                    colors.onSurface,
              ),
            ),

            const SizedBox(height: 12),

            _buildMesReservations(),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // TRAJETS DISPONIBLES
  // ============================================================

  Widget _buildTrajetsDisponibles() {

    final depart =
        _departController.text.trim();

    final destination =
        _destinationController.text.trim();

    if (depart.isEmpty ||
        destination.isEmpty) {
      return _emptyCard(
        context,
        icon:
            Icons.route_outlined,
        title:
            'Recherche invalide',
        subtitle:
            'Veuillez renseigner le départ et la destination.',
      );
    }

    return StreamBuilder<
        List<TrajetModel>>(
      // FIX: on réutilise le stream mis en cache au moment du
      // clic sur RECHERCHER, au lieu d'en recréer un nouveau à
      // chaque build (voir _rechercherTrajet).
      stream: _streamTrajets,

      builder:
          (context, snapshot) {

        if (snapshot.connectionState ==
            ConnectionState.waiting) {

          return const Center(
            child: Padding(
              padding:
                  EdgeInsets.all(25),
              child:
                  CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {

          return _emptyCard(
            context,
            icon:
                Icons.error_outline_rounded,
            title:
                'Erreur de recherche',
            subtitle:
                'Impossible de rechercher les trajets pour le moment.',
          );
        }

        final trajets =
            snapshot.data ?? [];

        if (trajets.isEmpty) {

          return _emptyCard(
            context,
            icon:
                Icons.route_outlined,
            title:
                'Aucun convoyeur trouvé',
            subtitle:
                'Aucun convoyeur disponible pour cette destination.',
          );
        }

        return Column(
          // FIX: clé unique par carte pour que Flutter réconcilie
          // correctement l'arbre de widgets/sémantique d'une frame
          // à l'autre (évite le crash 'parentDataDirty').
          children:
              trajets.map(
            (trajet) {

              return _trajetCard(
                context,
                trajet,
                key: ValueKey(trajet.id),
              );
            },
          ).toList(),
        );
      },
    );
  }

  // ============================================================
  // MES RÉSERVATIONS
  // ============================================================

  Widget _buildMesReservations() {

    return StreamBuilder<
        List<ReservationModel>>(
      stream:
          _reservationService
              .getMesReservations(),

      builder:
          (context, snapshot) {

        if (snapshot.connectionState ==
            ConnectionState.waiting) {

          return const Center(
            child: Padding(
              padding:
                  EdgeInsets.all(25),
              child:
                  CircularProgressIndicator(),
            ),
          );
        }

        if (snapshot.hasError) {

          return _emptyCard(
            context,
            icon:
                Icons.error_outline_rounded,
            title:
                'Erreur',
            subtitle:
                'Impossible de récupérer vos réservations.',
          );
        }

        final reservations =
            snapshot.data ?? [];

        final visibles =
            reservations.where(
          (reservation) {

            // FIX: les réservations "terminee" ne s'affichent
            // plus ici — comme pour "Mon trajet en cours" côté
            // convoyeur, un trajet terminé disparaît de l'écran
            // actif (elles resteront visibles dans l'Historique).
            return reservation.statut ==
                    'en_attente' ||
                reservation.statut ==
                    'acceptee';
          },
        ).toList();

        if (visibles.isEmpty) {

          return _emptyCard(
            context,
            icon:
                Icons.event_seat_outlined,
            title:
                'Aucune réservation',
            subtitle:
                'Le trajet que vous réserverez apparaîtra ici.',
          );
        }

        return Column(
          // FIX: clé unique par carte, même raison que ci-dessus.
          children:
              visibles.map(
            (reservation) {

              return _reservationCard(
                context,
                reservation,
                key: ValueKey(reservation.id),
              );
            },
          ).toList(),
        );
      },
    );
  }

  // ============================================================
  // TYPE BUTTON
  // ============================================================

  Widget _typeButton(
    BuildContext context, {
    required String type,
    required IconData icon,
    required String title,
  }) {

    final colors =
        Theme.of(context)
            .colorScheme;

    final bool selectionne =
        _typeTrajet == type;

    return GestureDetector(
      behavior:
          HitTestBehavior.opaque,

      onTap: () {
        _changerTypeTrajet(type);
      },

      child:
          AnimatedContainer(
        duration:
            const Duration(
          milliseconds: 200,
        ),

        height: 52,

        decoration:
            BoxDecoration(
          color: selectionne
              ? colors.primary
              : colors.surface,

          borderRadius:
              BorderRadius.circular(14),

          border:
              Border.all(
            color: selectionne
                ? colors.primary
                : colors.outline
                    .withOpacity(0.25),
          ),
        ),

        child: Row(
          mainAxisAlignment:
              MainAxisAlignment.center,

          children: [

            Icon(
              icon,
              color: selectionne
                  ? colors.onPrimary
                  : colors.onSurface
                      .withOpacity(0.60),
            ),

            const SizedBox(width: 8),

            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    FontWeight.bold,
                color: selectionne
                    ? colors.onPrimary
                    : colors.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CHAMP LOCALISATION
  // ============================================================

  Widget _locationField(
    BuildContext context, {
    required IconData icon,
    required Color color,
    required String title,
    required String hint,
    required TextEditingController controller,
    required bool enabled,
  }) {

    final colors =
        Theme.of(context)
            .colorScheme;

    return Container(
      width:
          double.infinity,

      decoration:
          BoxDecoration(
        color: enabled
            ? colors.surface
            : colors.onSurface
                .withOpacity(0.04),

        borderRadius:
            BorderRadius.circular(16),

        border:
            Border.all(
          color: enabled
              ? colors.outline
                  .withOpacity(0.20)
              : colors.outline
                  .withOpacity(0.10),
        ),
      ),

      child: Padding(
        padding:
            const EdgeInsets.all(15),

        child: Row(
          children: [

            Container(
              width: 44,
              height: 44,

              decoration:
                  BoxDecoration(
                color:
                    color.withOpacity(0.10),
                shape:
                    BoxShape.circle,
              ),

              child: Icon(
                icon,
                color: color,
              ),
            ),

            const SizedBox(width: 14),

            Expanded(
              child: TextField(
                controller:
                    controller,

                enabled:
                    enabled,

                textInputAction:
                    TextInputAction.done,

                decoration:
                    InputDecoration(
                  labelText:
                      title,

                  hintText:
                      hint,

                  border:
                      InputBorder.none,

                  isDense:
                      true,
                ),
              ),
            ),

            if (!enabled)

              Icon(
                Icons.lock_outline_rounded,
                size: 18,
                color: colors.onSurface
                    .withOpacity(0.35),
              ),
          ],
        ),
      ),
    );
  }

  // ============================================================
  // CARTE TRAJET
  // ============================================================

  Widget _trajetCard(
    BuildContext context,
    TrajetModel trajet, {
    Key? key,
  }) {

    final colors =
        Theme.of(context)
            .colorScheme;

    return Container(
      key: key,

      width:
          double.infinity,

      margin:
          const EdgeInsets.only(
        bottom: 15,
      ),

      padding:
          const EdgeInsets.all(16),

      decoration:
          BoxDecoration(
        color:
            colors.surface,

        borderRadius:
            BorderRadius.circular(18),

        border:
            Border.all(
          color:
              colors.outline
                  .withOpacity(0.15),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          // ==================================================
          // CONDUCTEUR
          // ==================================================

          Row(
            children: [

              Builder(
                builder: (context) {
                  final ImageProvider? photoProvider =
                      buildPhotoProvider(
                    trajet.photoConducteur,
                  );

                  return CircleAvatar(
                    radius: 27,
                    backgroundImage: photoProvider,
                    child: photoProvider == null
                        ? Icon(
                            Icons.person,
                            size: 28,
                            color: colors.primary,
                          )
                        : null,
                  );
                },
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    Text(
                      trajet.nomConducteur,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          const TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Row(
                      children: [

                        Icon(
                          Icons.phone_outlined,
                          size: 14,
                          color:
                              colors.primary,
                        ),

                        const SizedBox(width: 4),

                        Expanded(
                          child: Text(
                            trajet
                                .telephoneConducteur,
                            maxLines: 1,
                            overflow:
                                TextOverflow
                                    .ellipsis,
                            style:
                                TextStyle(
                              fontSize: 12,
                              color: colors
                                  .onSurface
                                  .withOpacity(
                                      0.60),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 3),

                    Text(
                      trajet
                          .descriptionVehicule,
                      maxLines: 1,
                      overflow:
                          TextOverflow.ellipsis,
                      style:
                          TextStyle(
                        fontSize: 11,
                        color: colors
                            .onSurface
                            .withOpacity(
                                0.55),
                      ),
                    ),
                  ],
                ),
              ),

              _statutBadge(
                context,
                'ACTIF',
                colors.tertiary,
              ),
            ],
          ),

          const SizedBox(height: 18),

          // ==================================================
          // ITINÉRAIRE
          // ==================================================

          Container(
            padding:
                const EdgeInsets.all(12),

            decoration:
                BoxDecoration(
              color:
                  colors.onSurface
                      .withOpacity(0.03),

              borderRadius:
                  BorderRadius.circular(14),
            ),

            child: Column(
              children: [

                _routeRow(
                  context,
                  Icons.my_location_rounded,
                  colors.primary,
                  'DÉPART',
                  trajet.depart,
                ),

                const SizedBox(height: 10),

                Padding(
                  padding:
                      const EdgeInsets.only(
                    left: 9,
                  ),

                  child: Align(
                    alignment:
                        Alignment.centerLeft,

                    child: Container(
                      width: 2,
                      height: 15,
                      color: colors.primary
                          .withOpacity(0.30),
                    ),
                  ),
                ),

                const SizedBox(height: 10),

                _routeRow(
                  context,
                  Icons.location_on_rounded,
                  colors.tertiary,
                  'DESTINATION',
                  trajet.destination,
                ),
              ],
            ),
          ),

          const SizedBox(height: 15),

          Divider(
            color: colors.outline
                .withOpacity(0.15),
          ),

          const SizedBox(height: 10),

          // ==================================================
          // INFORMATIONS
          // ==================================================

          Row(
            children: [

              Expanded(
                child: _trajetInfo(
                  context,
                  Icons.calendar_today_rounded,
                  '${trajet.dateDepart.day.toString().padLeft(2, '0')}/'
                  '${trajet.dateDepart.month.toString().padLeft(2, '0')}/'
                  '${trajet.dateDepart.year}',
                ),
              ),

              Expanded(
                child: _trajetInfo(
                  context,
                  Icons.access_time_rounded,
                  trajet.heureDepart,
                ),
              ),

              Expanded(
                child: _trajetInfo(
                  context,
                  Icons.event_seat_rounded,
                  '${trajet.placesDisponibles} place(s)',
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // ==================================================
          // PRIX
          // ==================================================

          // FIX v2: le prix et le bouton sont maintenant empilés
          // en Column (prix en haut, bouton pleine largeur en
          // dessous) au lieu d'être forcés sur une seule ligne.
          // La version précédente (Row + Expanded/Flexible)
          // pouvait encore disparaître complètement sur les
          // écrans étroits. Une Column ne peut structurellement
          // pas provoquer d'overflow horizontal ici : le prix a
          // toute la largeur disponible et le bouton aussi, l'un
          // au-dessus de l'autre.
          Row(
            children: [
              Icon(
                Icons.payments_outlined,
                color: colors.secondary,
                size: 21,
              ),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  '${trajet.prix.toStringAsFixed(0)} FCFA',
                  overflow:
                      TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight:
                        FontWeight.bold,
                    color: colors.secondary,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: ElevatedButton.icon(
              onPressed:
                  trajet.placesDisponibles >
                          0
                      ? () {
                          _ouvrirReservation(
                            trajet,
                          );
                        }
                      : null,

              icon: const Icon(
                Icons.event_seat_outlined,
                size: 18,
              ),

              label: Text(
                trajet.placesDisponibles > 0
                    ? 'Réserver'
                    : 'Complet',
              ),

              style:
                  ElevatedButton.styleFrom(
                backgroundColor:
                    colors.primary,
                foregroundColor:
                    colors.onPrimary,
                disabledBackgroundColor:
                    colors.outline
                        .withOpacity(0.30),
                disabledForegroundColor:
                    colors.onSurface
                        .withOpacity(0.50),
                elevation: 0,
                shape:
                    RoundedRectangleBorder(
                  borderRadius:
                      BorderRadius.circular(
                          12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CARTE RÉSERVATION
  // ============================================================

  Widget _reservationCard(
    BuildContext context,
    ReservationModel reservation, {
    Key? key,
  }) {

    final colors =
        Theme.of(context)
            .colorScheme;

    final bool terminee =
        reservation.statut ==
            'terminee';

    final bool acceptee =
        reservation.statut ==
            'acceptee';

    final bool attente =
        reservation.statut ==
            'en_attente';

    late Color statutColor;
    late String statutText;
    late IconData statutIcon;

    if (terminee) {

      statutColor =
          colors.outline;

      statutText =
          'TRAJET TERMINÉ';

      statutIcon =
          Icons.flag_rounded;

    } else if (acceptee) {

      statutColor =
          colors.tertiary;

      statutText =
          'RÉSERVATION ACCEPTÉE';

      statutIcon =
          Icons.check_circle_outline_rounded;

    } else {

      statutColor =
          colors.secondary;

      statutText =
          'EN ATTENTE';

      statutIcon =
          Icons.hourglass_top_rounded;
    }

    return Container(
      key: key,

      width:
          double.infinity,

      margin:
          const EdgeInsets.only(
        bottom: 12,
      ),

      padding:
          const EdgeInsets.all(16),

      decoration:
          BoxDecoration(
        color:
            colors.surface,

        borderRadius:
            BorderRadius.circular(18),

        border:
            Border.all(
          color:
              statutColor.withOpacity(
                  0.20),
        ),
      ),

      child: Column(
        crossAxisAlignment:
            CrossAxisAlignment.start,

        children: [

          Row(
            children: [

              Container(
                width: 44,
                height: 44,

                decoration:
                    BoxDecoration(
                  color:
                      statutColor
                          .withOpacity(
                              0.10),
                  shape:
                      BoxShape.circle,
                ),

                child: Icon(
                  statutIcon,
                  color:
                      statutColor,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,

                  children: [

                    const Text(
                      'Ma réservation',
                      style:
                          TextStyle(
                        fontSize: 15,
                        fontWeight:
                            FontWeight.bold,
                      ),
                    ),

                    const SizedBox(height: 4),

                    Text(
                      statutText,
                      style:
                          TextStyle(
                        fontSize: 10,
                        fontWeight:
                            FontWeight.bold,
                        color:
                            statutColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          // ==================================================
          // CONVOYEUR
          // ==================================================

          Row(
            children: [

              Builder(
                builder: (context) {
                  final ImageProvider? photoProvider =
                      buildPhotoProvider(
                    reservation.photoConvoyee,
                  );

                  return CircleAvatar(
                    radius: 23,
                    backgroundImage: photoProvider,
                    child: photoProvider == null
                        ? Icon(
                            Icons.person,
                            color: colors.primary,
                          )
                        : null,
                  );
                },
              ),

              const SizedBox(width: 10),

              Expanded(
                child: Text(
                  reservation
                          .nomConvoyee
                          .isEmpty
                      ? 'Convoyeur'
                      : reservation
                          .nomConvoyee,

                  style:
                      const TextStyle(
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          // ==================================================
          // TRAJET
          // ==================================================

          Container(
            width:
                double.infinity,

            padding:
                const EdgeInsets.all(12),

            decoration:
                BoxDecoration(
              color:
                  colors.onSurface
                      .withOpacity(0.04),

              borderRadius:
                  BorderRadius.circular(12),
            ),

            child: Column(
              crossAxisAlignment:
                  CrossAxisAlignment.start,

              children: [

                Text(
                  '${reservation.depart} → '
                  '${reservation.destination}',

                  style:
                      const TextStyle(
                    fontSize: 13,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 7),

                Row(
                  children: [

                    Icon(
                      Icons.calendar_today_rounded,
                      size: 14,
                      color: colors
                          .onSurface
                          .withOpacity(0.55),
                    ),

                    const SizedBox(width: 5),

                    Text(
                      '${reservation.dateDepart.day.toString().padLeft(2, '0')}/'
                      '${reservation.dateDepart.month.toString().padLeft(2, '0')}/'
                      '${reservation.dateDepart.year}',

                      style:
                          TextStyle(
                        fontSize: 11,
                        color: colors
                            .onSurface
                            .withOpacity(
                                0.60),
                      ),
                    ),

                    const SizedBox(width: 15),

                    Icon(
                      Icons.access_time_rounded,
                      size: 14,
                      color: colors
                          .onSurface
                          .withOpacity(0.55),
                    ),

                    const SizedBox(width: 5),

                    Text(
                      reservation
                          .heureDepart,

                      style:
                          TextStyle(
                        fontSize: 11,
                        color: colors
                            .onSurface
                            .withOpacity(
                                0.60),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 7),

                Text(
                  'Montant : '
                  '${reservation.montant.toStringAsFixed(0)} FCFA',

                  style:
                      TextStyle(
                    fontSize: 11,
                    color: colors
                        .onSurface
                        .withOpacity(
                            0.60),
                  ),
                ),
              ],
            ),
          ),

          // ==================================================
          // ANNULATION
          // ==================================================

          if (attente ||
              acceptee) ...[

            const SizedBox(height: 14),

            SizedBox(
              width:
                  double.infinity,

              height: 45,

              child:
                  OutlinedButton.icon(
                onPressed: () {
                  _annulerReservation(
                    reservation,
                  );
                },

                icon: Icon(
                  Icons.cancel_outlined,
                  size: 19,
                  color:
                      colors.error,
                ),

                label: Text(
                  attente
                      ? 'ANNULER LA DEMANDE'
                      : 'ANNULER LA RÉSERVATION',

                  style:
                      TextStyle(
                    fontWeight:
                        FontWeight.bold,
                    color:
                        colors.error,
                  ),
                ),

                style:
                    OutlinedButton.styleFrom(
                  foregroundColor:
                      colors.error,

                  side:
                      BorderSide(
                    color:
                        colors.error,
                  ),

                  shape:
                      RoundedRectangleBorder(
                    borderRadius:
                        BorderRadius.circular(
                            12),
                  ),
                ),
              ),
            ),
          ],

          // ==================================================
          // TERMINÉ
          // ==================================================

          if (terminee) ...[

            const SizedBox(height: 12),

            Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration:
                  BoxDecoration(
                color:
                    colors.outline
                        .withOpacity(
                            0.08),

                borderRadius:
                    BorderRadius.circular(
                        12),
              ),

              child: Row(
                children: [

                  Icon(
                    Icons
                        .check_circle_outline_rounded,
                    color:
                        colors.outline,
                    size: 20,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'Ce trajet est terminé.',
                      style:
                          TextStyle(
                        fontSize: 12,
                        fontWeight:
                            FontWeight.w600,
                        color:
                            colors.outline,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          // ==================================================
          // ATTENTE
          // ==================================================

          if (attente) ...[

            const SizedBox(height: 12),

            Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration:
                  BoxDecoration(
                color:
                    colors.secondary
                        .withOpacity(
                            0.08),

                borderRadius:
                    BorderRadius.circular(
                        12),
              ),

              child: Text(
                'Votre demande est en attente de validation '
                'par le convoyeur.',

                style:
                    TextStyle(
                  fontSize: 12,
                  color:
                      colors.secondary,
                ),
              ),
            ),
          ],

          // ==================================================
          // ACCEPTÉE
          // ==================================================

          if (acceptee) ...[

            const SizedBox(height: 12),

            Container(
              width:
                  double.infinity,

              padding:
                  const EdgeInsets.all(12),

              decoration:
                  BoxDecoration(
                color:
                    colors.tertiary
                        .withOpacity(
                            0.08),

                borderRadius:
                    BorderRadius.circular(
                        12),
              ),

              child: Row(
                children: [

                  Icon(
                    Icons.check_circle,
                    color:
                        colors.tertiary,
                    size: 20,
                  ),

                  const SizedBox(width: 8),

                  Expanded(
                    child: Text(
                      'Votre réservation est confirmée.',
                      style:
                          TextStyle(
                        fontSize: 12,
                        color:
                            colors.tertiary,
                        fontWeight:
                            FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  // ============================================================
  // ROUTE ROW
  // ============================================================

  Widget _routeRow(
    BuildContext context,
    IconData icon,
    Color color,
    String title,
    String value,
  ) {

    final colors =
        Theme.of(context)
            .colorScheme;

    return Row(
      crossAxisAlignment:
          CrossAxisAlignment.start,

      children: [

        Icon(
          icon,
          color: color,
          size: 20,
        ),

        const SizedBox(width: 10),

        Expanded(
          child: Column(
            crossAxisAlignment:
                CrossAxisAlignment.start,

            children: [

              Text(
                title,
                style:
                    TextStyle(
                  fontSize: 9,
                  fontWeight:
                      FontWeight.bold,
                  color: colors
                      .onSurface
                      .withOpacity(
                          0.50),
                ),
              ),

              const SizedBox(height: 2),

              Text(
                value,
                maxLines: 2,
                overflow:
                    TextOverflow.ellipsis,

                style:
                    const TextStyle(
                  fontSize: 14,
                  fontWeight:
                      FontWeight.bold,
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

    final colors =
        Theme.of(context)
            .colorScheme;

    return Row(
      children: [

        Icon(
          icon,
          size: 15,
          color: colors
              .onSurface
              .withOpacity(0.55),
        ),

        const SizedBox(width: 4),

        Expanded(
          child: Text(
            texte,
            overflow:
                TextOverflow.ellipsis,

            style:
                TextStyle(
              fontSize: 10,
              color: colors
                  .onSurface
                  .withOpacity(0.65),
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // BADGE
  // ============================================================

  Widget _statutBadge(
    BuildContext context,
    String texte,
    Color color,
  ) {

    return Container(
      padding:
          const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 5,
      ),

      decoration:
          BoxDecoration(
        color:
            color.withOpacity(0.10),

        borderRadius:
            BorderRadius.circular(20),
      ),

      child: Text(
        texte,

        style:
            TextStyle(
          color: color,
          fontSize: 10,
          fontWeight:
              FontWeight.bold,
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
  }) {

    final colors =
        Theme.of(context)
            .colorScheme;

    return Container(
      width:
          double.infinity,

      padding:
          const EdgeInsets.all(25),

      decoration:
          BoxDecoration(
        color:
            colors.surface,

        borderRadius:
            BorderRadius.circular(18),

        border:
            Border.all(
          color:
              colors.outline
                  .withOpacity(0.15),
        ),
      ),

      child: Column(
        children: [

          Icon(
            icon,
            size: 42,
            color:
                colors.primary
                    .withOpacity(0.65),
          ),

          const SizedBox(height: 12),

          Text(
            title,
            textAlign:
                TextAlign.center,

            style:
                const TextStyle(
              fontSize: 15,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(height: 5),

          Text(
            subtitle,
            textAlign:
                TextAlign.center,

            style:
                TextStyle(
              fontSize: 12,
              height: 1.4,
              color: colors
                  .onSurface
                  .withOpacity(0.50),
            ),
          ),
        ],
      ),
    );
  }
}
