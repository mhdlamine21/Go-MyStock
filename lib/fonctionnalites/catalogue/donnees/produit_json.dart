import "package:go_mystock/noyau/donnees/base_locale.dart";

// contrat partage avec les cloud functions, a versionner avant tout changement
// l'operation porte l'etat complet du produit et de ses declinaisons, pas une difference :
// le serveur garde la version la plus recente selon modifieLe
Map<String, Object?> produitVersJson(LigneProduit produit, List<LigneDeclinaison> declinaisons) {
  return {
    "produit": {
      "id": produit.id,
      "boutiqueId": produit.boutiqueId,
      "nom": produit.nom,
      "categorie": produit.categorie,
      "unite": produit.uniteDeBase.name,
      "estArchive": produit.estArchive,
      "creeLe": produit.creeLe.toUtc().toIso8601String(),
      "modifieLe": produit.modifieLe.toUtc().toIso8601String(),
    },
    "declinaisons": declinaisons.map(_declinaisonVersJson).toList(),
  };
}

Map<String, Object?> _declinaisonVersJson(LigneDeclinaison declinaison) {
  return {
    "id": declinaison.id,
    "produitId": declinaison.produitId,
    "libelle": declinaison.libelle,
    "codeBarres": declinaison.codeBarres,
    "prixDeVente": declinaison.prixDeVente,
    "seuilDAlerte": declinaison.seuilDAlerte,
    "estParDefaut": declinaison.estParDefaut,
    "estArchive": declinaison.estArchive,
    "creeLe": declinaison.creeLe.toUtc().toIso8601String(),
    "modifieLe": declinaison.modifieLe.toUtc().toIso8601String(),
  };
}
