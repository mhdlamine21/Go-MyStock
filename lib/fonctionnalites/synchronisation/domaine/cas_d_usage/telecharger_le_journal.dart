import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_journal_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/page_de_journal.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// recupere lots, couts, mouvements et ventes faits sur les autres telephones
// le stock est la somme des mouvements : une fois les mouvements ajoutes, il est juste
// chaque page est appliquee et son curseur garde avant la suivante : une coupure garde l'acquis
class TelechargerLeJournal implements ReceveurDeJournal {
  TelechargerLeJournal({required SourceDeJournal source, required DepotDuJournalRecu depot})
    : _source = source,
      _depot = depot;

  static const int TAILLE_DE_PAGE = 200;
  static const int NOMBRE_DE_PAGES_MAXIMUM_PAR_RESSOURCE = 100;

  final SourceDeJournal _source;
  final DepotDuJournalRecu _depot;

  @override
  Future<Resultat<BilanDuJournal>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.voirProduits)) {
      return const Echec<BilanDuJournal>(PermissionRefusee("ce role ne voit pas le journal"));
    }
    final compteurs = <RessourceDuJournal, int>{};
    var illisibles = 0;
    var pages = 0;

    for (final ressource in RessourceDuJournal.values) {
      // le prix d'achat n'est lu que par ceux qui ont le droit de le voir
      if (ressource == RessourceDuJournal.coutsDesLots &&
          !PolitiqueDePermissions.autorise(role, Permission.voirPrixAchat)) {
        continue;
      }
      var curseur = await _depot.curseur(boutiqueId, ressource);
      var estTerminee = false;
      var pagesDeLaRessource = 0;
      while (!estTerminee) {
        if (pagesDeLaRessource >= NOMBRE_DE_PAGES_MAXIMUM_PAR_RESSOURCE) {
          return const Echec<BilanDuJournal>(TelechargementSansFin());
        }
        final lecture = await _source.lire(
          ressource: ressource,
          curseur: curseur,
          limite: TAILLE_DE_PAGE,
        );
        final erreur = lecture.erreurOuNull;
        final page = lecture.valeurOuNull;
        if (erreur != null || page == null) {
          return Echec<BilanDuJournal>(erreur ?? const ReponseDeCatalogueInvalide());
        }
        pagesDeLaRessource += 1;
        pages += 1;
        final application = await _depot.appliquer(
          boutiqueId: boutiqueId,
          ressource: ressource,
          page: page,
        );
        compteurs[ressource] = (compteurs[ressource] ?? 0) + application.nouveaux;
        illisibles += application.illisibles;
        if (page.estComplet) {
          estTerminee = true;
          continue;
        }
        // une page pleine qui ne fait pas avancer le curseur bouclerait sans fin
        if (page.curseur == curseur) {
          return const Echec<BilanDuJournal>(TelechargementSansFin());
        }
        curseur = page.curseur;
      }
    }
    return Succes<BilanDuJournal>(
      BilanDuJournal(
        lotsRecus: compteurs[RessourceDuJournal.lots] ?? 0,
        coutsRecus: compteurs[RessourceDuJournal.coutsDesLots] ?? 0,
        mouvementsRecus: compteurs[RessourceDuJournal.mouvements] ?? 0,
        ventesRecues: compteurs[RessourceDuJournal.ventes] ?? 0,
        utilisateursRecus: compteurs[RessourceDuJournal.utilisateurs] ?? 0,
        documentsIllisibles: illisibles,
        nombreDePages: pages,
      ),
    );
  }
}
