import "package:meta/meta.dart";

enum RaisonDArret { terminee, horsLigne, serveurIndisponible, sessionExpiree, dejaEnCours }

@immutable
final class BilanDeSynchro {
  const BilanDeSynchro({
    required this.envoyees,
    required this.refusees,
    required this.raisonDArret,
    this.echecs = 0,
  });

  final int envoyees;

  // bloquees tout de suite car le serveur les a refusees
  final int refusees;
  final int echecs;
  final RaisonDArret raisonDArret;

  bool get estComplete => raisonDArret == RaisonDArret.terminee;
}

// ce que l'indicateur de synchro affiche : honnete, chiffre, jamais un simple « ok »
@immutable
final class EtatDeSynchro {
  const EtatDeSynchro({required this.nombreEnAttente, required this.nombreBloquees});

  final int nombreEnAttente;
  final int nombreBloquees;

  bool get estAJour => nombreEnAttente == 0 && nombreBloquees == 0;

  bool get aBesoinDuGerant => nombreBloquees > 0;
}
