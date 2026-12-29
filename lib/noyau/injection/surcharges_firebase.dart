import "package:cloud_functions/cloud_functions.dart";
import "package:firebase_auth/firebase_auth.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/donnees/identite_serveur_firebase.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/passerelle_d_identite_firebase.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/passerelle_firebase.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_catalogue_firebase.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/source_de_journal_firebase.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/injection/initialisation_firebase.dart";

// la region la plus proche du senegal parmi celles de firebase, la meme que les fonctions
const String REGION_DES_FONCTIONS = "europe-west1";

// remplace les fournisseurs factices par les vrais, seulement quand firebase est pret
// sans firebase : liste vide, la synchro reste desactivee et l'appli marche hors ligne
List<Override> surchargesFirebase(EtatDeFirebase etat) {
  if (!etat.estPret) {
    return const [];
  }
  final fonctions = FirebaseFunctions.instanceFor(region: REGION_DES_FONCTIONS);
  return [
    fournisseurPasserelleServeur.overrideWithValue(PasserelleFirebase(fonctions)),
    fournisseurSourceDeCatalogue.overrideWithValue(SourceDeCatalogueFirebase(fonctions)),
    fournisseurSourceDeJournal.overrideWithValue(SourceDeJournalFirebase(fonctions)),
    fournisseurPasserelleDIdentite.overrideWithValue(PasserelleDIdentiteFirebase(fonctions)),
    fournisseurIdentiteServeur.overrideWithValue(IdentiteServeurFirebase(FirebaseAuth.instance)),
  ];
}
