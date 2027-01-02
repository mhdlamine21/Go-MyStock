import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";

// contrat partage avec les cloud functions, a versionner avant tout changement
extension VenteJson on Vente {
  Map<String, Object?> versJson() {
    return {
      "id": id,
      "boutiqueId": boutiqueId,
      "emplacementId": emplacementId,
      "utilisateurId": utilisateurId,
      "creeLe": creeLe.toUtc().toIso8601String(),
      "sousTotal": sousTotal.francs,
      "remiseMontant": remiseMontant.francs,
      "remisePourcentage": remisePourcentage,
      "total": total.francs,
      "montantRecu": argentRecu.francs,
      "modeDePaiement": modeDePaiement.name,
      "clientNom": clientNom,
      "statut": statut.name,
      "motifDerogation": motifDerogation,
      "remiseApprouveePar": remiseApprouveePar,
      "lignes": lignes.map((ligne) => ligne.versJson()).toList(),
    };
  }
}

extension LigneDeVenteJson on LigneDeVente {
  Map<String, Object?> versJson() {
    return {
      "id": id,
      "declinaisonId": declinaisonId,
      "libelle": libelle,
      "quantite": quantite.unites,
      "prixUnitaire": prixUnitaire.francs,
      "prixSouhaite": prixSouhaite?.francs,
      "diviseurDePrix": diviseurDePrix,
      "totalLigne": totalLigne.francs,
      "montantPaye": paye.francs,
    };
  }
}
