import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_catalogue_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/receveur_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_telechargement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/lot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// recupere les produits crees ou modifies ailleurs, page par page, a partir du dernier curseur
// chaque page est appliquee et son curseur gardee avant la suivante : une coupure garde l'acquis
class TelechargerLeCatalogue implements ReceveurDeCatalogue {
  TelechargerLeCatalogue({
    required SourceDeCatalogue source,
    required DepotDuCatalogueRecu depot,
  }) : _source = source,
       _depot = depot;

  static const int TAILLE_DE_PAGE = 200;
  static const int NOMBRE_DE_PAGES_MAXIMUM = 50;

  final SourceDeCatalogue _source;
  final DepotDuCatalogueRecu _depot;

  @override
  Future<Resultat<BilanDeTelechargement>> executer({
    required String boutiqueId,
    required Role role,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.voirProduits)) {
      return const Echec<BilanDeTelechargement>(
        PermissionRefusee("ce role ne voit pas les produits"),
      );
    }
    var curseur = await _depot.curseur(boutiqueId);
    var produits = 0;
    var declinaisons = 0;
    var doubles = 0;
    var pages = 0;

    while (pages < NOMBRE_DE_PAGES_MAXIMUM) {
      final lecture = await _source.lireDepuis(curseur: curseur, limite: TAILLE_DE_PAGE);
      final erreur = lecture.erreurOuNull;
      final lot = lecture.valeurOuNull;
      if (erreur != null || lot == null) {
        return Echec<BilanDeTelechargement>(erreur ?? const ReponseDeCatalogueInvalide());
      }
      pages += 1;
      final application = await _depot.appliquer(boutiqueId: boutiqueId, lot: lot);
      produits += application.produitsAppliques;
      declinaisons += application.declinaisonsAppliquees;
      doubles += application.nombreDeCodesEnDouble;
      if (lot.estComplet) {
        return Succes<BilanDeTelechargement>(
          BilanDeTelechargement(
            produitsAppliques: produits,
            declinaisonsAppliquees: declinaisons,
            nombreDePages: pages,
            nombreDeCodesEnDouble: doubles,
          ),
        );
      }
      // une page pleine qui ne fait pas avancer le curseur bouclerait sans fin
      if (lot.curseur == curseur && lot.produits.length + lot.declinaisons.length > 0) {
        return const Echec<BilanDeTelechargement>(TelechargementSansFin());
      }
      curseur = lot.curseur;
    }
    return const Echec<BilanDeTelechargement>(TelechargementSansFin());
  }
}
