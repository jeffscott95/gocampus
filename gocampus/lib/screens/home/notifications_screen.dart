import 'package:flutter/material.dart';

import '../../models/user_model.dart';
import '../../models/notification_model.dart';
import '../../services/notification_service.dart';

class NotificationsScreen extends StatefulWidget {
  final UserModel user;

  const NotificationsScreen({
    super.key,
    required this.user,
  });

  @override
  State<NotificationsScreen> createState() =>
      _NotificationsScreenState();
}

class _NotificationsScreenState
    extends State<NotificationsScreen> {
  // ============================================================
  // SERVICE
  // ============================================================

  final NotificationService _notificationService =
      NotificationService();

  // ============================================================
  // MARQUER TOUTES LES NOTIFICATIONS COMME LUES
  // ============================================================

  Future<void> _marquerToutesCommeLues() async {
    try {
      await _notificationService.marquerToutesCommeLues();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Toutes les notifications sont maintenant lues.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _afficherErreur(
        _nettoyerErreur(e),
      );
    }
  }

  // ============================================================
  // MARQUER UNE NOTIFICATION COMME LUE
  // ============================================================

  Future<void> _marquerCommeLue(
    NotificationModel notification,
  ) async {
    if (notification.lue) return;

    try {
      await _notificationService.marquerCommeLue(
        notification.id,
      );
    } catch (e) {
      if (!mounted) return;

      _afficherErreur(
        _nettoyerErreur(e),
      );
    }
  }

  // ============================================================
  // SUPPRIMER UNE NOTIFICATION
  // ============================================================

  Future<void> _supprimerNotification(
    NotificationModel notification,
  ) async {
    try {
      await _notificationService.supprimerNotification(
        notification.id,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Notification supprimée.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _afficherErreur(
        _nettoyerErreur(e),
      );
    }
  }

  // ============================================================
  // SUPPRIMER TOUTES LES NOTIFICATIONS
  // ============================================================

  Future<void> _supprimerToutesLesNotifications() async {
    final bool? confirmer = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Supprimer toutes les notifications ?',
          ),
          content: const Text(
            'Toutes vos notifications seront définitivement supprimées.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text('ANNULER'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text('SUPPRIMER'),
            ),
          ],
        );
      },
    );

    if (confirmer != true) return;

    try {
      await _notificationService
          .supprimerToutesMesNotifications();

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Toutes les notifications ont été supprimées.',
          ),
          duration: Duration(seconds: 2),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      _afficherErreur(
        _nettoyerErreur(e),
      );
    }
  }

  // ============================================================
  // NETTOYER MESSAGE ERREUR
  // ============================================================

  String _nettoyerErreur(Object erreur) {
    return erreur
        .toString()
        .replaceFirst(
          'Exception: ',
          '',
        );
  }

  // ============================================================
  // AFFICHER ERREUR
  // ============================================================

  void _afficherErreur(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
      ),
    );
  }

  // ============================================================
  // FORMAT DATE
  // ============================================================

  String _formatDate(DateTime date) {
    final DateTime maintenant = DateTime.now();

    final DateTime aujourdHui = DateTime(
      maintenant.year,
      maintenant.month,
      maintenant.day,
    );

    final DateTime dateNotification = DateTime(
      date.year,
      date.month,
      date.day,
    );

    final int difference =
        aujourdHui.difference(dateNotification).inDays;

    if (difference == 0) {
      return "Aujourd'hui à ${_formatHeure(date)}";
    }

    if (difference == 1) {
      return 'Hier à ${_formatHeure(date)}';
    }

    if (difference < 7 && difference > 1) {
      return '${_nomJour(date.weekday)} à ${_formatHeure(date)}';
    }

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year} à ${_formatHeure(date)}';
  }

  // ============================================================
  // FORMAT HEURE
  // ============================================================

  String _formatHeure(DateTime date) {
    return '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }

  // ============================================================
  // NOM DU JOUR
  // ============================================================

  String _nomJour(int jour) {
    const List<String> jours = [
      'Lundi',
      'Mardi',
      'Mercredi',
      'Jeudi',
      'Vendredi',
      'Samedi',
      'Dimanche',
    ];

    return jours[jour - 1];
  }

  // ============================================================
  // ICÔNE SELON LE TYPE
  // ============================================================

  IconData _iconNotification(String type) {
    switch (type) {
      case 'reservation':
      case 'nouvelle_reservation':
        return Icons.person_add_alt_1_rounded;

      case 'reservation_acceptee':
      case 'reservation_validee':
        return Icons.check_circle_rounded;

      case 'reservation_rejetee':
        return Icons.cancel_rounded;

      case 'reservation_annulee':
        return Icons.person_remove_rounded;

      case 'trajet':
        return Icons.route_rounded;

      case 'trajet_annule':
        return Icons.route_outlined;

      case 'trajet_termine':
        return Icons.flag_rounded;

      case 'systeme':
        return Icons.settings_rounded;

      case 'information':
        return Icons.info_outline_rounded;

      case 'generale':
        return Icons.notifications_rounded;

      default:
        return Icons.notifications_none_rounded;
    }
  }

  // ============================================================
  // COULEUR SELON LE TYPE
  // ============================================================

  Color _couleurNotification(
    BuildContext context,
    String type,
  ) {
    final ColorScheme colors =
        Theme.of(context).colorScheme;

    switch (type) {
      case 'reservation_acceptee':
      case 'reservation_validee':
      case 'trajet_termine':
        return colors.tertiary;

      case 'reservation_rejetee':
      case 'trajet_annule':
        return Colors.red;

      case 'reservation_annulee':
        return Colors.orange;

      case 'nouvelle_reservation':
      case 'reservation':
        return colors.primary;

      case 'systeme':
        return colors.primary;

      case 'information':
        return colors.secondary;

      default:
        return colors.primary;
    }
  }

  // ============================================================
  // TEXTE TYPE NOTIFICATION
  // ============================================================

  String _texteType(String type) {
    switch (type) {
      case 'reservation':
      case 'nouvelle_reservation':
        return 'Réservation';

      case 'reservation_acceptee':
      case 'reservation_validee':
        return 'Réservation acceptée';

      case 'reservation_rejetee':
        return 'Réservation rejetée';

      case 'reservation_annulee':
        return 'Réservation annulée';

      case 'trajet':
        return 'Trajet';

      case 'trajet_annule':
        return 'Trajet annulé';

      case 'trajet_termine':
        return 'Trajet terminé';

      case 'systeme':
        return 'Système';

      case 'information':
        return 'Information';

      case 'generale':
        return 'Information';

      default:
        return 'Notification';
    }
  }

  // ============================================================
  // ACTION QUAND ON CLIQUE
  // ============================================================

  Future<void> _ouvrirNotification(
    NotificationModel notification,
  ) async {
    await _marquerCommeLue(notification);

    if (!mounted) return;

    /*
     * Pour le moment, on marque simplement
     * la notification comme lue.
     *
     * Plus tard, nous pourrons ajouter ici :
     *
     * - ouverture de la réservation
     * - ouverture du trajet
     * - ouverture de la page des demandes
     * - ouverture de la page du trajet terminé
     *
     * grâce à :
     *
     * notification.trajetId
     * notification.reservationId
     */

    if (notification.trajetId != null ||
        notification.reservationId != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _texteType(notification.type),
          ),
          duration: const Duration(
            seconds: 1,
          ),
        ),
      );
    }
  }

  // ============================================================
  // BUILD
  // ============================================================

  @override
  Widget build(BuildContext context) {
    final ColorScheme colors =
        Theme.of(context).colorScheme;

    return SafeArea(
      child: StreamBuilder<List<NotificationModel>>(
        stream: _notificationService.getMesNotifications(),
        builder: (
          context,
          snapshot,
        ) {
          // ====================================================
          // CHARGEMENT
          // ====================================================

          if (snapshot.connectionState ==
              ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          // ====================================================
          // ERREUR
          // ====================================================

          if (snapshot.hasError) {
            return _buildErreur(
              context,
              snapshot.error.toString(),
            );
          }

          // ====================================================
          // DONNÉES
          // ====================================================

          final List<NotificationModel> notifications =
              snapshot.data ?? [];

          // ====================================================
          // AUCUNE NOTIFICATION
          // ====================================================

          if (notifications.isEmpty) {
            return _buildEtatVide(context);
          }

          // ====================================================
          // SÉPARER AUJOURD'HUI / ANCIENNES
          // ====================================================

          final DateTime maintenant = DateTime.now();

          final List<NotificationModel> aujourdHui =
              notifications.where(
            (notification) {
              return notification.dateCreation.year ==
                      maintenant.year &&
                  notification.dateCreation.month ==
                      maintenant.month &&
                  notification.dateCreation.day ==
                      maintenant.day;
            },
          ).toList();

          final List<NotificationModel> anciennes =
              notifications.where(
            (notification) {
              return notification.dateCreation.year !=
                      maintenant.year ||
                  notification.dateCreation.month !=
                      maintenant.month ||
                  notification.dateCreation.day !=
                      maintenant.day;
            },
          ).toList();

          // ====================================================
          // NON LUES
          // ====================================================

          final int nombreNonLues =
              notifications.where(
            (notification) {
              return !notification.lue;
            },
          ).length;

          // ====================================================
          // INTERFACE
          // ====================================================

          return RefreshIndicator(
            onRefresh: () async {
              await Future.delayed(
                const Duration(
                  milliseconds: 400,
                ),
              );
            },
            child: ListView(
              physics:
                  const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(
                20,
                20,
                20,
                30,
              ),
              children: [
                // ==========================================
                // EN-TÊTE
                // ==========================================

                Row(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment:
                            CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Notifications',
                            style: TextStyle(
                              fontSize: 26,
                              fontWeight:
                                  FontWeight.bold,
                            ),
                          ),

                          const SizedBox(
                            height: 6,
                          ),

                          Text(
                            nombreNonLues == 0
                                ? 'Toutes vos notifications sont lues.'
                                : '$nombreNonLues notification${nombreNonLues > 1 ? 's' : ''} non lue${nombreNonLues > 1 ? 's' : ''}.',
                            style: TextStyle(
                              fontSize: 13,
                              color: colors
                                  .onSurface
                                  .withOpacity(
                                0.55,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // ========================================
                    // MENU
                    // ========================================

                    PopupMenuButton<String>(
                      tooltip: 'Options',
                      onSelected: (value) {
                        if (value == 'lire') {
                          _marquerToutesCommeLues();
                        }

                        if (value == 'supprimer') {
                          _supprimerToutesLesNotifications();
                        }
                      },
                      itemBuilder: (context) {
                        return [
                          if (nombreNonLues > 0)
                            const PopupMenuItem<String>(
                              value: 'lire',
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.done_all_rounded,
                                  ),
                                  SizedBox(
                                    width: 10,
                                  ),
                                  Text(
                                    'Tout marquer comme lu',
                                  ),
                                ],
                              ),
                            ),
                          const PopupMenuItem<String>(
                            value: 'supprimer',
                            child: Row(
                              children: [
                                Icon(
                                  Icons.delete_sweep_outlined,
                                  color: Colors.red,
                                ),
                                SizedBox(
                                  width: 10,
                                ),
                                Text(
                                  'Tout supprimer',
                                ),
                              ],
                            ),
                          ),
                        ];
                      },
                    ),
                  ],
                ),

                const SizedBox(
                  height: 25,
                ),

                // ==========================================
                // AUJOURD'HUI
                // ==========================================

                if (aujourdHui.isNotEmpty) ...[
                  const Text(
                    "Aujourd'hui",
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  ...aujourdHui.map(
                    (notification) {
                      return Padding(
                        padding:
                            const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: _notificationTile(
                          context,
                          notification,
                        ),
                      );
                    },
                  ),
                ],

                // ==========================================
                // ANCIENNES
                // ==========================================

                if (anciennes.isNotEmpty) ...[
                  const SizedBox(
                    height: 15,
                  ),

                  const Text(
                    'Plus ancien',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight:
                          FontWeight.bold,
                    ),
                  ),

                  const SizedBox(
                    height: 12,
                  ),

                  ...anciennes.map(
                    (notification) {
                      return Padding(
                        padding:
                            const EdgeInsets.only(
                          bottom: 10,
                        ),
                        child: _notificationTile(
                          context,
                          notification,
                        ),
                      );
                    },
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }

  // ============================================================
  // CARTE NOTIFICATION
  // ============================================================

  Widget _notificationTile(
    BuildContext context,
    NotificationModel notification,
  ) {
    final ColorScheme colors =
        Theme.of(context).colorScheme;

    final Color couleur =
        _couleurNotification(
      context,
      notification.type,
    );

    final IconData icon =
        _iconNotification(
      notification.type,
    );

    return Dismissible(
      key: ValueKey(
        notification.id,
      ),

      direction:
          DismissDirection.endToStart,

      confirmDismiss: (_) async {
        return await _confirmerSuppression(
          context,
        );
      },

      onDismissed: (_) {
        _supprimerNotification(
          notification,
        );
      },

      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(
          right: 20,
        ),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius:
              BorderRadius.circular(16),
        ),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: Colors.white,
        ),
      ),

      child: InkWell(
        borderRadius:
            BorderRadius.circular(16),

        onTap: () {
          _ouvrirNotification(
            notification,
          );
        },

        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(15),

          decoration: BoxDecoration(
            color: notification.lue
                ? colors.surface
                : couleur.withOpacity(0.07),

            borderRadius:
                BorderRadius.circular(16),

            border: Border.all(
              color: notification.lue
                  ? colors.onSurface.withOpacity(
                      0.08,
                    )
                  : couleur.withOpacity(
                      0.20,
                    ),
            ),
          ),

          child: Row(
            crossAxisAlignment:
                CrossAxisAlignment.start,
            children: [
              // ============================================
              // ICÔNE
              // ============================================

              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: couleur.withOpacity(
                    0.12,
                  ),
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  icon,
                  color: couleur,
                  size: 23,
                ),
              ),

              const SizedBox(
                width: 12,
              ),

              // ============================================
              // CONTENU
              // ============================================

              Expanded(
                child: Column(
                  crossAxisAlignment:
                      CrossAxisAlignment.start,
                  children: [
                    // ======================================
                    // TITRE
                    // ======================================

                    Row(
                      crossAxisAlignment:
                          CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            notification.titre,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight:
                                  notification.lue
                                      ? FontWeight.w600
                                      : FontWeight.bold,
                            ),
                          ),
                        ),

                        if (!notification.lue)
                          Container(
                            width: 9,
                            height: 9,
                            margin:
                                const EdgeInsets.only(
                              left: 8,
                              top: 4,
                            ),
                            decoration:
                                BoxDecoration(
                              color: couleur,
                              shape:
                                  BoxShape.circle,
                            ),
                          ),
                      ],
                    ),

                    const SizedBox(
                      height: 6,
                    ),

                    // ======================================
                    // MESSAGE
                    // ======================================

                    Text(
                      notification.message,
                      style: TextStyle(
                        fontSize: 12,
                        height: 1.35,
                        color: colors
                            .onSurface
                            .withOpacity(
                          0.60,
                        ),
                      ),
                    ),

                    const SizedBox(
                      height: 8,
                    ),

                    // ======================================
                    // TYPE + DATE
                    // ======================================

                    Row(
                      children: [
                        Text(
                          _texteType(
                            notification.type,
                          ),
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight:
                                FontWeight.w600,
                            color: couleur,
                          ),
                        ),

                        const SizedBox(
                          width: 8,
                        ),

                        Text(
                          '•',
                          style: TextStyle(
                            fontSize: 10,
                            color: colors
                                .onSurface
                                .withOpacity(
                              0.30,
                            ),
                          ),
                        ),

                        const SizedBox(
                          width: 8,
                        ),

                        Expanded(
                          child: Text(
                            _formatDate(
                              notification
                                  .dateCreation,
                            ),
                            style: TextStyle(
                              fontSize: 10,
                              color: colors
                                  .onSurface
                                  .withOpacity(
                                0.40,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),

                    // ======================================
                    // INDICATION
                    // ======================================

                    if (notification.trajetId != null ||
                        notification.reservationId !=
                            null) ...[
                      const SizedBox(
                        height: 8,
                      ),
                      Row(
                        children: [
                          Icon(
                            Icons.touch_app_rounded,
                            size: 13,
                            color: couleur,
                          ),
                          const SizedBox(
                            width: 4,
                          ),
                          Text(
                            'Appuyez pour voir les détails',
                            style: TextStyle(
                              fontSize: 10,
                              color: couleur,
                              fontWeight:
                                  FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ============================================================
  // CONFIRMATION SUPPRESSION
  // ============================================================

  Future<bool> _confirmerSuppression(
    BuildContext context,
  ) async {
    final bool? resultat =
        await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(
            'Supprimer la notification ?',
          ),
          content: const Text(
            'Cette notification sera définitivement supprimée.',
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  false,
                );
              },
              child: const Text(
                'ANNULER',
              ),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(
                  dialogContext,
                  true,
                );
              },
              child: const Text(
                'SUPPRIMER',
              ),
            ),
          ],
        );
      },
    );

    return resultat ?? false;
  }

  // ============================================================
  // ÉTAT VIDE
  // ============================================================

  Widget _buildEtatVide(
    BuildContext context,
  ) {
    final ColorScheme colors =
        Theme.of(context).colorScheme;

    return SafeArea(
      child: ListView(
        physics:
            const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(
          20,
          20,
          20,
          30,
        ),
        children: [
          const Text(
            'Notifications',
            style: TextStyle(
              fontSize: 26,
              fontWeight:
                  FontWeight.bold,
            ),
          ),

          const SizedBox(
            height: 6,
          ),

          Text(
            'Restez informé de vos trajets et activités.',
            style: TextStyle(
              fontSize: 14,
              color: colors.onSurface
                  .withOpacity(0.55),
            ),
          ),

          const SizedBox(
            height: 40,
          ),

          Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(
              horizontal: 20,
              vertical: 45,
            ),
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius:
                  BorderRadius.circular(20),
              border: Border.all(
                color: colors.onSurface
                    .withOpacity(0.08),
              ),
            ),
            child: Column(
              children: [
                Container(
                  width: 75,
                  height: 75,
                  decoration:
                      BoxDecoration(
                    color: colors.primary
                        .withOpacity(0.08),
                    shape:
                        BoxShape.circle,
                  ),
                  child: Icon(
                    Icons
                        .notifications_none_rounded,
                    size: 38,
                    color: colors.primary
                        .withOpacity(0.65),
                  ),
                ),

                const SizedBox(
                  height: 18,
                ),

                const Text(
                  'Aucune notification',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight:
                        FontWeight.bold,
                  ),
                ),

                const SizedBox(
                  height: 7,
                ),

                Text(
                  'Vos nouvelles notifications apparaîtront ici.',
                  textAlign:
                      TextAlign.center,
                  style: TextStyle(
                    fontSize: 12,
                    color: colors
                        .onSurface
                        .withOpacity(0.50),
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
  // ERREUR
  // ============================================================

  Widget _buildErreur(
    BuildContext context,
    String erreur,
  ) {
    final ColorScheme colors =
        Theme.of(context).colorScheme;

    return SafeArea(
      child: Center(
        child: Padding(
          padding:
              const EdgeInsets.all(25),
          child: Column(
            mainAxisSize:
                MainAxisSize.min,
            children: [
              Icon(
                Icons.error_outline_rounded,
                size: 55,
                color: Colors.red
                    .withOpacity(0.70),
              ),

              const SizedBox(
                height: 15,
              ),

              const Text(
                'Impossible de charger les notifications',
                textAlign:
                    TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight:
                      FontWeight.bold,
                ),
              ),

              const SizedBox(
                height: 8,
              ),

              Text(
                erreur,
                textAlign:
                    TextAlign.center,
                style: TextStyle(
                  fontSize: 12,
                  color: colors
                      .onSurface
                      .withOpacity(0.55),
                ),
              ),

              const SizedBox(
                height: 20,
              ),

              ElevatedButton.icon(
                onPressed: () {
                  setState(() {});
                },
                icon: const Icon(
                  Icons.refresh_rounded,
                ),
                label: const Text(
                  'RÉESSAYER',
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}