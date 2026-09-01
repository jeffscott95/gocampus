
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { logger } = require("firebase-functions");
const admin = require("firebase-admin");

admin.initializeApp();

const db = admin.firestore();

/**
 * ============================================================
 * GO CAMPUS
 * SYNCHRONISATION AUTOMATIQUE DES TRAJETS
 * ============================================================
 *
 * Toutes les minutes :
 *
 * 1. Recherche les trajets actifs.
 * 2. Construit leur date/heure réelle de départ.
 * 3. Si l'heure de départ est atteinte :
 *      trajet.statut = "termine"
 *
 * 4. Toutes les réservations liées au trajet :
 *      en_attente -> terminee
 *      validee    -> terminee
 *
 * Le changement est effectué directement dans Firestore.
 *
 * Les applications Flutter du convoyeur et du convoyé
 * récupèrent automatiquement le changement grâce aux snapshots().
 *
 * ============================================================
 */

exports.terminerTrajetsAutomatiquement = onSchedule(
  {
    schedule: "* * * * *",
    timeZone: "Africa/Lome",
    region: "europe-west1",
    memory: "256MiB",
    timeoutSeconds: 120,
  },
  async (event) => {
    logger.info(
      "Début de la vérification automatique des trajets."
    );

    const maintenant = new Date();

    try {
      // ========================================================
      // RÉCUPÉRER LES TRAJETS ACTIFS
      // ========================================================

      const trajetsSnapshot = await db
        .collection("trajets")
        .where("statut", "==", "actif")
        .get();

      if (trajetsSnapshot.empty) {
        logger.info("Aucun trajet actif à vérifier.");
        return;
      }

      logger.info(
        `${trajetsSnapshot.size} trajet(s) actif(s) trouvé(s).`
      );

      // ========================================================
      // TRAITER LES TRAJETS
      // ========================================================

      for (const trajetDoc of trajetsSnapshot.docs) {
        const trajet = trajetDoc.data();

        try {
          const dateDepart = construireDateDepart(
            trajet.dateDepart,
            trajet.heureDepart
          );

          // Si la date/heure est impossible à interpréter,
          // on ne modifie pas le trajet.
          if (!dateDepart) {
            logger.warn(
              `Date de départ invalide pour le trajet ${trajetDoc.id}.`,
              {
                dateDepart: trajet.dateDepart,
                heureDepart: trajet.heureDepart,
              }
            );

            continue;
          }

          // ====================================================
          // L'HEURE DE DÉPART EST-ELLE ARRIVÉE ?
          // ====================================================

          if (maintenant < dateDepart) {
            continue;
          }

          logger.info(
            `Trajet ${trajetDoc.id} arrivé à son heure de départ.`
          );

          // ====================================================
          // TRANSACTION
          // ====================================================

          await db.runTransaction(async (transaction) => {
            const trajetRef = db
              .collection("trajets")
              .doc(trajetDoc.id);

            const trajetSnapshot = await transaction.get(
              trajetRef
            );

            if (!trajetSnapshot.exists) {
              return;
            }

            const trajetActuel = trajetSnapshot.data();

            if (!trajetActuel) {
              return;
            }

            // Un autre processus a peut-être déjà terminé
            // le trajet entre-temps.
            if (trajetActuel.statut !== "actif") {
              return;
            }

            // ==================================================
            // TERMINER LE TRAJET
            // ==================================================

            transaction.update(trajetRef, {
              statut: "termine",
              dateTerminaison:
                admin.firestore.FieldValue.serverTimestamp(),
            });

            logger.info(
              `Trajet ${trajetDoc.id} marqué comme terminé.`
            );
          });

          // ====================================================
          // TERMINER LES RÉSERVATIONS
          // ====================================================

          await terminerReservationsDuTrajet(
            trajetDoc.id
          );

          logger.info(
            `Synchronisation terminée pour le trajet ${trajetDoc.id}.`
          );
        } catch (error) {
          logger.error(
            `Erreur lors du traitement du trajet ${trajetDoc.id}.`,
            error
          );
        }
      }

      logger.info(
        "Fin de la vérification automatique des trajets."
      );
    } catch (error) {
      logger.error(
        "Erreur générale lors de la vérification des trajets.",
        error
      );

      throw error;
    }
  }
);

/**
 * ============================================================
 * CONSTRUIRE LA DATE DE DÉPART
 * ============================================================
 *
 * Accepte principalement :
 *
 * dateDepart :
 *   - Firestore Timestamp
 *   - Date
 *   - String
 *
 * heureDepart :
 *   - "08:30"
 *   - "18:45"
 *
 * Exemple :
 *
 * dateDepart = 2026-08-24
 * heureDepart = 14:30
 *
 * Résultat :
 *
 * 2026-08-24 14:30
 *
 * ============================================================
 */

function construireDateDepart(dateDepart, heureDepart) {
  if (!dateDepart || !heureDepart) {
    return null;
  }

  // ============================================================
  // CONVERTIR LA DATE
  // ============================================================

  let date;

  // Firestore Timestamp
  if (
    dateDepart &&
    typeof dateDepart.toDate === "function"
  ) {
    date = dateDepart.toDate();
  }

  // JavaScript Date
  else if (dateDepart instanceof Date) {
    date = new Date(dateDepart.getTime());
  }

  // String
  else if (typeof dateDepart === "string") {
    date = new Date(dateDepart);
  }

  // Objet Firestore Timestamp sérialisé
  else if (
    typeof dateDepart === "object" &&
    dateDepart._seconds !== undefined
  ) {
    date = new Date(
      dateDepart._seconds * 1000
    );
  }

  else {
    return null;
  }

  if (isNaN(date.getTime())) {
    return null;
  }

  // ============================================================
  // CONVERTIR L'HEURE
  // ============================================================

  const heureString = String(heureDepart).trim();

  const match = heureString.match(
    /^(\d{1,2}):(\d{2})$/
  );

  if (!match) {
    return null;
  }

  let heures = parseInt(match[1], 10);
  let minutes = parseInt(match[2], 10);

  if (
    heures < 0 ||
    heures > 23 ||
    minutes < 0 ||
    minutes > 59
  ) {
    return null;
  }

  // ============================================================
  // CONSTRUIRE LA DATE LOCALE AFRICA/LOME
  // ============================================================
  //
  // Cloud Functions utilise UTC en interne.
  //
  // Lomé = UTC+0.
  //
  // On utilise donc directement les valeurs UTC.
  //

  const annee = date.getUTCFullYear();
  const mois = date.getUTCMonth();
  const jour = date.getUTCDate();

  return new Date(
    Date.UTC(
      annee,
      mois,
      jour,
      heures,
      minutes,
      0,
      0
    )
  );
}

/**
 * ============================================================
 * TERMINER LES RÉSERVATIONS D'UN TRAJET
 * ============================================================
 *
 * Recherche toutes les réservations du trajet qui sont :
 *
 *   - en_attente
 *   - validee
 *
 * puis les transforme en :
 *
 *   - terminee
 *
 * ============================================================
 */

async function terminerReservationsDuTrajet(trajetId) {
  const reservationsRef = db.collection(
    "reservations"
  );

  const snapshot = await reservationsRef
    .where(
      "trajetId",
      "==",
      trajetId
    )
    .where(
      "statut",
      "in",
      ["en_attente", "validee"]
    )
    .get();

  if (snapshot.empty) {
    logger.info(
      `Aucune réservation active pour le trajet ${trajetId}.`
    );

    return;
  }

  logger.info(
    `${snapshot.size} réservation(s) à terminer pour le trajet ${trajetId}.`
  );

  // ============================================================
  // FIRESTORE BATCH
  // ============================================================

  let batch = db.batch();
  let compteur = 0;

  for (const reservationDoc of snapshot.docs) {
    batch.update(
      reservationDoc.ref,
      {
        statut: "terminee",
        dateTerminaison:
          admin.firestore.FieldValue.serverTimestamp(),
      }
    );

    compteur++;

    // Firestore limite un batch à 500 opérations.
    if (compteur === 500) {
      await batch.commit();

      batch = db.batch();
      compteur = 0;
    }
  }

  // Commit du dernier batch
  if (compteur > 0) {
    await batch.commit();
  }

  logger.info(
    `Réservations du trajet ${trajetId} synchronisées.`
  );
}
