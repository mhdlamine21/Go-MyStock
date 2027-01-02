import "package:cloud_firestore/cloud_firestore.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/service_d_authentification_firebase.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/passerelle_firestore.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/fournisseur_sauvegarde.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_catalogue_firestore.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_journal_firestore.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/injection/initialisation_firebase.dart";

// remplace les fournisseurs factices par les vrais acces Firestore directs quand firebase est pret
// sans firebase : liste vide, la synchro reste desactivee et l'appli marche hors ligne
List<Override> surchargesFirebase(EtatDeFirebase etat) {
  if (!etat.estPret) {
    return const [];
  }
  final firestore = FirebaseFirestore.instance;
  final auth = FirebaseAuth.instance;
  return [
    fournisseurFirebaseActif.overrideWithValue(true),
    fournisseurServiceAuthentificationCloud.overrideWithValue(
      ServiceDAuthentificationFirebase.firebase(auth: auth, firestore: firestore),
    ),
    fournisseurPasserelleServeur.overrideWithValue(
      PasserelleFirestore.firebase(firestore: firestore, auth: auth),
    ),
    fournisseurSourceDeCatalogue.overrideWithValue(
      SourceDeCatalogueFirestore(firestore: firestore, auth: auth),
    ),
    fournisseurSourceDeJournal.overrideWithValue(
      SourceDeJournalFirestore(firestore: firestore, auth: auth),
    ),
    fournisseurServiceSauvegarde.overrideWithValue(
      ServiceSauvegardeEtRestaurationFirestore(StockageCloudFirestore(firestore)),
    ),
    fournisseurConnexionServeur.overrideWith(
      (ref) => auth.authStateChanges().map((utilisateur) => utilisateur != null),
    ),
    fournisseurCompteServeurConnecte.overrideWithValue(auth.currentUser != null),
  ];
}
