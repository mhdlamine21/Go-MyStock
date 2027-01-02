import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/synchronisation/donnees/chargeur_sauvegarde_locale.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/sauvegarde_et_restauration_firestore.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

// null quand Firebase est desactive : l'application reste 100 % hors ligne
final fournisseurServiceSauvegarde = Provider<ServiceSauvegardeEtRestaurationFirestore?>((ref) {
  return null;
});

final fournisseurChargeurSauvegardeLocale = Provider<ChargeurSauvegardeLocale>((ref) {
  return ChargeurSauvegardeLocale(ref.watch(fournisseurBaseLocale));
});
