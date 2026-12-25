import "package:meta/meta.dart";

// les ressources du journal que le serveur rend, dans l'ordre ou on les applique
// les lots d'abord : les mouvements et les couts s'y rattachent
enum RessourceDuJournal {
  lots("lots"),
  coutsDesLots("couts_lots"),
  mouvements("mouvements"),
  ventes("ventes"),
  utilisateurs("utilisateurs"),
  reglages("reglages");

  const RessourceDuJournal(this.nomServeur);

  // nom de la collection cote serveur, aussi cle du curseur local
  final String nomServeur;
}

// une page de documents bruts : la lecture et la verification se font a l'application locale
@immutable
final class PageDeJournal {
  const PageDeJournal({
    required this.documents,
    required this.curseur,
    required this.estComplet,
  });

  final List<Map<Object?, Object?>> documents;
  final String? curseur;
  final bool estComplet;
}

@immutable
final class BilanDuJournal {
  const BilanDuJournal({
    required this.lotsRecus,
    required this.coutsRecus,
    required this.mouvementsRecus,
    required this.ventesRecues,
    required this.documentsIllisibles,
    required this.nombreDePages,
    this.utilisateursRecus = 0,
  });

  final int lotsRecus;
  final int coutsRecus;
  final int mouvementsRecus;
  final int ventesRecues;

  // comptes nouveaux ou modifies ailleurs : nom, role et statut, jamais de code secret
  final int utilisateursRecus;

  // un document mal forme est ignore et compte, il ne bloque jamais les suivants
  final int documentsIllisibles;
  final int nombreDePages;
}
