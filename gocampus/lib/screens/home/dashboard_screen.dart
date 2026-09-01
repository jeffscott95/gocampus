import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../../models/user_model.dart';

class DashboardScreen extends StatefulWidget {
  final UserModel user;

  const DashboardScreen({
    super.key,
    required this.user,
  });

  @override
  State<DashboardScreen> createState() =>
      _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  // ============================================================
  // CHARGEMENT
  // ============================================================

  bool _chargement = true;

  // ============================================================
  // CONVOYEUR
  // ============================================================

  int _nombreTrajets = 0;
  int _trajetsActifs = 0;
  int _trajetsTermines = 0;
  int _trajetsAnnules = 0;

  int _placesProposees = 0;
  int _placesDisponibles = 0;
  int _placesReservees = 0;

  int _reservationsEnAttente = 0;
  int _reservationsValidees = 0;
  int _convoyesTransportes = 0;

  double _revenus = 0;

  // ============================================================
  // CONVOYÉ
  // ============================================================

  int _nombreReservations = 0;
  int _reservationsEnAttenteConvoyee = 0;
  int _reservationsValideesConvoyee = 0;
  int _reservationsTerminees = 0;
  int _reservationsRejetees = 0;
  int _reservationsAnnulees = 0;

  int _placesReserveesConvoyee = 0;

  double _montantDepense = 0;

  // ============================================================
  // GÉNÉRAL
  // ============================================================

  double _noteMoyenne = 0;

  // Animation
  late AnimationController _animController;
  late Animation<double> _fadeAnim;
  late Animation<Offset> _slideAnim;

  // ============================================================
  // INITIALISATION
  // ============================================================

  @override
  void initState() {
    super.initState();

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _fadeAnim = CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    );

    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 0.08),
      end: Offset.zero,
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _chargerStatistiques();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  // ============================================================
  // ACTUALISER
  // ============================================================

  Future<void> _actualiser() async {
    await _chargerStatistiques();
  }

  // ============================================================
  // CHARGER STATISTIQUES
  // ============================================================

  Future<void> _chargerStatistiques() async {
    if (!mounted) return;

    setState(() {
      _chargement = true;
    });

    try {
      if (_estConvoyeur) {
        await _chargerStatistiquesConvoyeur();
      } else {
        await _chargerStatistiquesConvoyee();
      }

      await _chargerNoteUtilisateur();
    } catch (e, stackTrace) {
      debugPrint('Erreur Dashboard : $e');
      debugPrint('StackTrace : $stackTrace');

      if (mounted) {
        _showError('Impossible de charger les statistiques.');
      }
    } finally {
      if (!mounted) return;

      setState(() {
        _chargement = false;
      });

      _animController.forward(from: 0);
    }
  }

  // ============================================================
  // STATISTIQUES CONVOYEUR
  // ============================================================

  Future<void> _chargerStatistiquesConvoyeur() async {
    final String userId = widget.user.uid;

    final QuerySnapshot<Map<String, dynamic>> trajetsSnapshot =
        await _firestore
            .collection('trajets')
            .where('uidConducteur', isEqualTo: userId)
            .get();

    int nombreTrajets = 0;
    int trajetsActifs = 0;
    int trajetsTermines = 0;
    int trajetsAnnules = 0;

    int placesProposees = 0;
    int placesDisponibles = 0;

    final List<String> trajetsIds = [];

    for (final doc in trajetsSnapshot.docs) {
      final Map<String, dynamic> data = doc.data();

      trajetsIds.add(doc.id);
      nombreTrajets++;

      final String statut =
          data['statut']?.toString().toLowerCase() ?? 'actif';

      final int placesTotales = _toInt(data['placesTotales']);
      final int placesDispo = _toInt(data['placesDisponibles']);

      placesProposees += placesTotales;
      placesDisponibles += placesDispo;

      if (statut == 'actif') trajetsActifs++;
      if (statut == 'termine' || statut == 'terminee') {
        trajetsTermines++;
      }
      if (statut == 'annule' ||
          statut == 'annulee' ||
          statut == 'annulé' ||
          statut == 'annulée') {
        trajetsAnnules++;
      }
    }

    int reservationsEnAttente = 0;
    int reservationsValidees = 0;
    int convoyesTransportes = 0;
    int placesReservees = 0;
    double revenus = 0;

    if (trajetsIds.isNotEmpty) {
      final QuerySnapshot<Map<String, dynamic>>
          reservationsSnapshot = await _firestore
              .collection('reservations')
              .where('convoyeurId', isEqualTo: userId)
              .get();

      for (final doc in reservationsSnapshot.docs) {
        final Map<String, dynamic> data = doc.data();

        final String statut =
            data['statut']?.toString().toLowerCase() ??
                'en_attente';

        final int nombrePlaces = _toInt(data['nombrePlaces']);
        final double montant = _toDouble(data['montant']);
        final String trajetId =
            data['trajetId']?.toString() ?? '';

        if (!trajetsIds.contains(trajetId)) continue;

        if (statut == 'en_attente') reservationsEnAttente++;

        if (statut == 'validee' || statut == 'validée') {
          reservationsValidees++;
          placesReservees += nombrePlaces;
        }

        if (statut == 'terminee' || statut == 'terminée') {
          convoyesTransportes += nombrePlaces;
          placesReservees += nombrePlaces;
          revenus += montant;
        }
      }
    }

    final int placesReserveesActuelles =
        placesProposees - placesDisponibles;

    if (!mounted) return;

    setState(() {
      _nombreTrajets = nombreTrajets;
      _trajetsActifs = trajetsActifs;
      _trajetsTermines = trajetsTermines;
      _trajetsAnnules = trajetsAnnules;
      _placesProposees = placesProposees;
      _placesDisponibles = placesDisponibles;
      _placesReservees = placesReserveesActuelles >= 0
          ? placesReserveesActuelles
          : placesReservees;
      _reservationsEnAttente = reservationsEnAttente;
      _reservationsValidees = reservationsValidees;
      _convoyesTransportes = convoyesTransportes;
      _revenus = revenus;
    });
  }

  // ============================================================
  // STATISTIQUES CONVOYÉ
  // ============================================================

  Future<void> _chargerStatistiquesConvoyee() async {
    final String userId = widget.user.uid;

    final QuerySnapshot<Map<String, dynamic>> snapshot =
        await _firestore
            .collection('reservations')
            .where('convoyeeId', isEqualTo: userId)
            .get();

    int nombreReservations = 0;
    int enAttente = 0;
    int validees = 0;
    int terminees = 0;
    int rejetees = 0;
    int annulees = 0;
    int placesReservees = 0;
    double montantDepense = 0;

    for (final doc in snapshot.docs) {
      final Map<String, dynamic> data = doc.data();

      nombreReservations++;

      final String statut =
          data['statut']?.toString().toLowerCase() ??
              'en_attente';

      final int nombrePlaces = _toInt(data['nombrePlaces']);
      final double montant = _toDouble(data['montant']);

      if (statut == 'en_attente') enAttente++;

      if (statut == 'validee' || statut == 'validée') {
        validees++;
        placesReservees += nombrePlaces;
        montantDepense += montant;
      }

      if (statut == 'terminee' || statut == 'terminée') {
        terminees++;
        placesReservees += nombrePlaces;
        montantDepense += montant;
      }

      if (statut == 'rejetee' || statut == 'rejetée') {
        rejetees++;
      }

      if (statut == 'annulee' || statut == 'annulée') {
        annulees++;
      }
    }

    if (!mounted) return;

    setState(() {
      _nombreReservations = nombreReservations;
      _reservationsEnAttenteConvoyee = enAttente;
      _reservationsValideesConvoyee = validees;
      _reservationsTerminees = terminees;
      _reservationsRejetees = rejetees;
      _reservationsAnnulees = annulees;
      _placesReserveesConvoyee = placesReservees;
      _montantDepense = montantDepense;
    });
  }

  // ============================================================
  // NOTE UTILISATEUR
  // ============================================================

  Future<void> _chargerNoteUtilisateur() async {
    try {
      final DocumentSnapshot<Map<String, dynamic>> document =
          await _firestore
              .collection('users')
              .doc(widget.user.uid)
              .get();

      if (!document.exists) return;

      final Map<String, dynamic>? data = document.data();
      if (data == null) return;

      final double note = _toDouble(
        data['noteMoyenne'] ?? data['note'] ?? data['rating'],
      );

      if (!mounted) return;

      setState(() {
        _noteMoyenne = note.clamp(0, 5);
      });
    } catch (e) {
      debugPrint('Erreur note : $e');
    }
  }

  // ============================================================
  // MODE
  // ============================================================

  bool get _estConvoyeur {
    return widget.user.modeActuel.toLowerCase().trim() ==
        'convoyeur';
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return SafeArea(
      child: RefreshIndicator(
        color: colors.primary,
        onRefresh: _actualiser,
        child: _chargement
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.of(context).size.height * 0.6,
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          SizedBox(
                            width: 42,
                            height: 42,
                            child: CircularProgressIndicator(
                              strokeWidth: 3,
                              color: colors.primary,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Chargement des statistiques...',
                            style: TextStyle(
                              color: colors.onSurface.withOpacity(0.6),
                              fontSize: 13,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            : FadeTransition(
                opacity: _fadeAnim,
                child: SlideTransition(
                  position: _slideAnim,
                  child: ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                    children: [
                      _buildHeader(context, isDark),
                      const SizedBox(height: 22),
                      _buildModeCard(context, isDark),
                      const SizedBox(height: 28),
                      _buildSectionTitle(context, 'Vue d’ensemble'),
                      const SizedBox(height: 14),
                      _estConvoyeur
                          ? _buildDashboardConvoyeur(context, isDark)
                          : _buildDashboardConvoyee(context, isDark),
                      const SizedBox(height: 28),
                      _buildNoteCard(context, isDark),
                      const SizedBox(height: 16),
                      _buildObjectifCard(context, isDark),
                      const SizedBox(height: 16),
                      _buildConseilCard(context, isDark),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  // ============================================================
  // SECTION TITLE
  // ============================================================

  Widget _buildSectionTitle(BuildContext context, String title) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        Container(
          width: 4,
          height: 18,
          decoration: BoxDecoration(
            color: colors.primary,
            borderRadius: BorderRadius.circular(4),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.3,
            color: colors.onSurface,
          ),
        ),
      ],
    );
  }

  // ============================================================
  // HEADER
  // ============================================================

  Widget _buildHeader(BuildContext context, bool isDark) {
    final colors = Theme.of(context).colorScheme;

    return Row(
      children: [
        _buildPhotoProfil(context),
        const SizedBox(width: 14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Bonjour 👋',
                style: TextStyle(
                  fontSize: 13,
                  color: colors.onSurface.withOpacity(0.55),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                widget.user.nom,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                  color: colors.onSurface,
                ),
              ),
            ],
          ),
        ),
        Container(
          decoration: BoxDecoration(
            color: colors.primary.withOpacity(isDark ? 0.15 : 0.08),
            borderRadius: BorderRadius.circular(14),
          ),
          child: IconButton(
            onPressed: _actualiser,
            tooltip: 'Actualiser',
            icon: Icon(
              Icons.refresh_rounded,
              color: colors.primary,
            ),
          ),
        ),
      ],
    );
  }

  // ============================================================
  // PHOTO
  // ============================================================

  Widget _buildPhotoProfil(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final String photo = widget.user.photoUrl;

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: [
            colors.primary,
            colors.primary.withOpacity(0.5),
            Colors.orangeAccent.withOpacity(0.7),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: CircleAvatar(
        radius: 28,
        backgroundColor: colors.surface,
        backgroundImage: photo.isNotEmpty ? NetworkImage(photo) : null,
        child: photo.isEmpty
            ? Text(
                widget.user.nom.isNotEmpty
                    ? widget.user.nom[0].toUpperCase()
                    : '?',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: colors.primary,
                ),
              )
            : null,
      ),
    );
  }

  // ============================================================
  // MODE CARD (FUTURISTE)
  // ============================================================

  Widget _buildModeCard(BuildContext context, bool isDark) {
    final colors = Theme.of(context).colorScheme;
    final bool convoyeur = _estConvoyeur;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: convoyeur
              ? [
                  colors.primary,
                  colors.primary.withOpacity(0.85),
                  const Color(0xFF0D47A1),
                ]
              : [
                  Colors.orange.shade600,
                  Colors.orange.shade500,
                  Colors.deepOrange.shade400,
                ],
        ),
        boxShadow: [
          BoxShadow(
            color: (convoyeur ? colors.primary : Colors.orange)
                .withOpacity(0.35),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              shape: BoxShape.circle,
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
                width: 1.5,
              ),
            ),
            child: Icon(
              convoyeur
                  ? Icons.directions_car_filled_rounded
                  : Icons.person_pin_circle_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Mode actuel',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.8),
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  convoyeur ? 'Convoyeur' : 'Convoyé',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.4,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 7,
            ),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.22),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.3),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 7,
                  height: 7,
                  decoration: const BoxDecoration(
                    color: Color(0xFF69F0AE),
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                const Text(
                  'Actif',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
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
  // DASHBOARD CONVOYEUR
  // ============================================================

  Widget _buildDashboardConvoyeur(BuildContext context, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.route_rounded,
                title: 'Trajets proposés',
                value: '$_nombreTrajets',
                accent: Theme.of(context).colorScheme.primary,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.directions_car_filled_rounded,
                title: 'Trajets actifs',
                value: '$_trajetsActifs',
                accent: Colors.orange,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.people_alt_rounded,
                title: 'Convoyés transportés',
                value: '$_convoyesTransportes',
                accent: Colors.green,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.event_seat_rounded,
                title: 'Places proposées',
                value: '$_placesProposees',
                accent: Theme.of(context).colorScheme.primary,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.event_available_rounded,
                title: 'Places réservées',
                value: '$_placesReservees',
                accent: Colors.orange,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.event_seat_outlined,
                title: 'Places disponibles',
                value: '$_placesDisponibles',
                accent: Colors.green,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.pending_actions_rounded,
                title: 'Demandes en attente',
                value: '$_reservationsEnAttente',
                accent: Colors.orange,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.check_circle_rounded,
                title: 'Réservations validées',
                value: '$_reservationsValidees',
                accent: Colors.green,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _statCard(
          context,
          icon: Icons.flag_rounded,
          title: 'Trajets terminés',
          value: '$_trajetsTermines',
          accent: Theme.of(context).colorScheme.primary,
          isDark: isDark,
          horizontal: true,
        ),
        const SizedBox(height: 12),
        _statCard(
          context,
          icon: Icons.payments_rounded,
          title: 'Revenus',
          value: '${_formatMontant(_revenus)} F',
          accent: Colors.orange,
          isDark: isDark,
          horizontal: true,
          highlight: true,
        ),
        if (_trajetsAnnules > 0) ...[
          const SizedBox(height: 12),
          _statCard(
            context,
            icon: Icons.cancel_rounded,
            title: 'Trajets annulés',
            value: '$_trajetsAnnules',
            accent: Colors.redAccent,
            isDark: isDark,
            horizontal: true,
          ),
        ],
      ],
    );
  }

  // ============================================================
  // DASHBOARD CONVOYÉ
  // ============================================================

  Widget _buildDashboardConvoyee(BuildContext context, bool isDark) {
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.book_online_rounded,
                title: 'Réservations',
                value: '$_nombreReservations',
                accent: Theme.of(context).colorScheme.primary,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.pending_actions_rounded,
                title: 'En attente',
                value: '$_reservationsEnAttenteConvoyee',
                accent: Colors.orange,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.check_circle_rounded,
                title: 'Validées',
                value: '$_reservationsValideesConvoyee',
                accent: Colors.green,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.flag_rounded,
                title: 'Trajets effectués',
                value: '$_reservationsTerminees',
                accent: Theme.of(context).colorScheme.primary,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _statCard(
                context,
                icon: Icons.event_seat_rounded,
                title: 'Places réservées',
                value: '$_placesReserveesConvoyee',
                accent: Colors.orange,
                isDark: isDark,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _statCard(
                context,
                icon: Icons.cancel_rounded,
                title: 'Annulées',
                value: '$_reservationsAnnulees',
                accent: Colors.redAccent,
                isDark: isDark,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _statCard(
          context,
          icon: Icons.payments_rounded,
          title: 'Dépenses',
          value: '${_formatMontant(_montantDepense)} F',
          accent: Colors.orange,
          isDark: isDark,
          horizontal: true,
          highlight: true,
        ),
        if (_reservationsRejetees > 0) ...[
          const SizedBox(height: 12),
          _statCard(
            context,
            icon: Icons.block_rounded,
            title: 'Réservations rejetées',
            value: '$_reservationsRejetees',
            accent: Colors.redAccent,
            isDark: isDark,
            horizontal: true,
          ),
        ],
      ],
    );
  }

  // ============================================================
  // STAT CARD (FUTURISTE)
  // ============================================================

  Widget _statCard(
    BuildContext context, {
    required IconData icon,
    required String title,
    required String value,
    required Color accent,
    required bool isDark,
    bool horizontal = false,
    bool highlight = false,
  }) {
    final colors = Theme.of(context).colorScheme;

    final bgColor = isDark
        ? colors.surface.withOpacity(0.7)
        : colors.surface;

    if (horizontal) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlight
                ? accent.withOpacity(0.35)
                : colors.onSurface.withOpacity(0.06),
          ),
          boxShadow: [
            if (!isDark)
              BoxShadow(
                color: Colors.black.withOpacity(0.04),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            if (highlight)
              BoxShadow(
                color: accent.withOpacity(0.12),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
          ],
        ),
        child: Row(
          children: [
            _buildStatIcon(context, icon, accent),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                  color: colors.onSurface.withOpacity(0.65),
                ),
              ),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: highlight ? accent : colors.onSurface,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.onSurface.withOpacity(0.06),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildStatIcon(context, icon, accent),
          const SizedBox(height: 14),
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.6,
              color: colors.onSurface,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              height: 1.3,
              fontWeight: FontWeight.w500,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatIcon(
    BuildContext context,
    IconData icon,
    Color accent,
  ) {
    return Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: accent.withOpacity(0.12),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Icon(
        icon,
        color: accent,
        size: 22,
      ),
    );
  }

  // ============================================================
  // NOTE
  // ============================================================

  Widget _buildNoteCard(BuildContext context, bool isDark) {
    final colors = Theme.of(context).colorScheme;
    final double note = _noteMoyenne.clamp(0, 5);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? colors.surface.withOpacity(0.7) : colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: colors.onSurface.withOpacity(0.06),
        ),
        boxShadow: [
          if (!isDark)
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, 4),
            ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  Colors.amber.shade400,
                  Colors.orange.shade400,
                ],
              ),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.amber.withOpacity(0.35),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(
              Icons.star_rounded,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Ma note',
                  style: TextStyle(
                    fontSize: 12,
                    color: colors.onSurface.withOpacity(0.55),
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  note == 0
                      ? 'Pas encore de note'
                      : '${note.toStringAsFixed(1)} / 5',
                  style: TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w800,
                    color: colors.onSurface,
                  ),
                ),
              ],
            ),
          ),
          if (note > 0)
            Row(
              children: List.generate(5, (index) {
                return Icon(
                  index < note.round()
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: Colors.amber,
                  size: 20,
                );
              }),
            ),
        ],
      ),
    );
  }

  // ============================================================
  // OBJECTIF
  // ============================================================

  Widget _buildObjectifCard(BuildContext context, bool isDark) {
    final colors = Theme.of(context).colorScheme;

    final int valeur =
        _estConvoyeur ? _nombreTrajets : _nombreReservations;
    const int objectif = 10;
    final double progression = (valeur / objectif).clamp(0.0, 1.0);
    final int pourcentage = (progression * 100).round();

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.primary.withOpacity(isDark ? 0.18 : 0.08),
            colors.primary.withOpacity(isDark ? 0.08 : 0.03),
          ],
        ),
        border: Border.all(
          color: colors.primary.withOpacity(0.18),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.emoji_events_rounded,
                color: colors.primary,
                size: 24,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Objectif personnel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: colors.onSurface,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 5,
                ),
                decoration: BoxDecoration(
                  color: colors.primary.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$pourcentage %',
                  style: TextStyle(
                    color: colors.primary,
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _estConvoyeur
                ? '$valeur / $objectif trajets proposés'
                : '$valeur / $objectif réservations',
            style: TextStyle(
              fontSize: 13,
              color: colors.onSurface.withOpacity(0.6),
            ),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: LinearProgressIndicator(
              value: progression,
              minHeight: 10,
              backgroundColor: colors.onSurface.withOpacity(0.08),
              valueColor: AlwaysStoppedAnimation<Color>(colors.primary),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            progression >= 1
                ? '🎉 Objectif atteint ! Bravo'
                : 'Continuez comme ça pour atteindre votre objectif.',
            style: TextStyle(
              fontSize: 12,
              color: colors.onSurface.withOpacity(0.55),
            ),
          ),
        ],
      ),
    );
  }

  // ============================================================
  // CONSEIL
  // ============================================================

  Widget _buildConseilCard(BuildContext context, bool isDark) {
    final colors = Theme.of(context).colorScheme;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        color: isDark
            ? Colors.green.withOpacity(0.08)
            : Colors.green.withOpacity(0.06),
        border: Border.all(
          color: Colors.green.withOpacity(0.2),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: Colors.green.withOpacity(0.15),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.lightbulb_rounded,
              color: Colors.green,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Conseil GoCampus',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  _estConvoyeur
                      ? 'Publiez régulièrement vos trajets et renseignez correctement vos informations pour inspirer confiance aux convoyés.'
                      : 'Réservez vos trajets suffisamment tôt pour avoir plus de chances de trouver une place disponible.',
                  style: TextStyle(
                    fontSize: 12.5,
                    height: 1.45,
                    color: colors.onSurface.withOpacity(0.65),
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
  // HELPERS (inchangés)
  // ============================================================

  int _toInt(dynamic value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) return int.tryParse(value) ?? 0;
    return 0;
  }

  double _toDouble(dynamic value) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  String _formatMontant(double montant) {
    return montant.round().toString().replaceAllMapped(
          RegExp(r'\B(?=(\d{3})+(?!\d))'),
          (match) => ' ',
        );
  }

  void _showError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }
}