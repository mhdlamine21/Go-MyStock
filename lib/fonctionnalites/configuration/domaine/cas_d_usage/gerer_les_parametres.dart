import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/erreurs_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/entites/parametres_de_boutique.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// le delai de verrouillage se lit pour tous, car chaque appareil l'applique a la connexion
// seul le gerant change le nom de la boutique et le delai
class GererLesParametres {
  GererLesParametres({required DepotDeParametres depotDeParametres, required Horloge horloge})
    : _depotDeParametres = depotDeParametres,
      _horloge = horloge;

  final DepotDeParametres _depotDeParametres;
  final Horloge _horloge;

  Future<ParametresDeBoutique?> lire(String boutiqueId) {
    return _depotDeParametres.lire(boutiqueId);
  }

  Future<Resultat<ParametresDeBoutique>> enregistrer({
    required String boutiqueId,
    required Role role,
    required String nomDeBoutique,
    required int delaiEnMinutes,
    bool remplirPrixAutomatiquement = true,
    int plafondCreditParDefaut = 0,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.gererParametres)) {
      return const Echec<ParametresDeBoutique>(
        PermissionRefusee("seul le gerant change les parametres"),
      );
    }
    final nom = nomDeBoutique.trim();
    if (nom.isEmpty) {
      return const Echec<ParametresDeBoutique>(ParametresInvalides("le nom est obligatoire"));
    }
    if (nom.length > LONGUEUR_NOM_DE_BOUTIQUE_MAXIMUM) {
      return const Echec<ParametresDeBoutique>(ParametresInvalides("le nom est trop long"));
    }
    if (!ParametresDeBoutique.estDelaiAutorise(delaiEnMinutes)) {
      return const Echec<ParametresDeBoutique>(
        ParametresInvalides("ce delai de verrouillage n'est pas propose"),
      );
    }
    final existants = await _depotDeParametres.lire(boutiqueId);
    if (existants == null) {
      return const Echec<ParametresDeBoutique>(ParametresInvalides("boutique inconnue"));
    }
    if (plafondCreditParDefaut < 0) {
      return const Echec<ParametresDeBoutique>(
        ParametresInvalides("le plafond de credit ne peut pas etre negatif"),
      );
    }
    await _depotDeParametres.enregistrer(
      boutiqueId: boutiqueId,
      nomDeBoutique: nom,
      delaiDInactiviteEnMinutes: delaiEnMinutes,
      remplirPrixAutomatiquement: remplirPrixAutomatiquement,
      plafondCreditParDefaut: plafondCreditParDefaut,
      modifieLe: _horloge.maintenant(),
    );
    return Succes<ParametresDeBoutique>(
      ParametresDeBoutique(
        nomDeBoutique: nom,
        delaiDInactivite: Duration(minutes: delaiEnMinutes),
        remplirPrixAutomatiquement: remplirPrixAutomatiquement,
        plafondCreditParDefaut: plafondCreditParDefaut,
      ),
    );
  }
}
