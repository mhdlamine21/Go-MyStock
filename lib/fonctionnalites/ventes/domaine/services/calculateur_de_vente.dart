import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/ligne_de_panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/remise.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

@immutable
final class TotauxDeVente {
  const TotauxDeVente({
    required this.sousTotal,
    required this.remiseMontant,
    required this.total,
    this.remisePourcentage,
  });

  final Montant sousTotal;
  final Montant remiseMontant;
  final Montant total;
  final int? remisePourcentage;
}

abstract final class CalculateurDeVente {
  static Resultat<TotauxDeVente> calculer({
    required List<LigneDePanier> lignes,
    Remise? remise,
  }) {
    var sousTotal = Montant.zero;
    for (final ligne in lignes) {
      sousTotal = sousTotal + ligne.total;
    }

    final remiseDemandee = remise;
    if (remiseDemandee == null) {
      return Succes<TotauxDeVente>(
        TotauxDeVente(sousTotal: sousTotal, remiseMontant: Montant.zero, total: sousTotal),
      );
    }

    if (remiseDemandee is RemiseEnPourcentage) {
      final pourcentage = remiseDemandee.pourcentage;
      if (pourcentage < 0 || pourcentage > POURCENTAGE_MAXIMUM) {
        return const Echec<TotauxDeVente>(
          RemiseInvalide("le pourcentage doit etre entre 0 et 100"),
        );
      }
      final remiseMontant = sousTotal.remiseEnPourcentage(pourcentage);
      return Succes<TotauxDeVente>(
        TotauxDeVente(
          sousTotal: sousTotal,
          remiseMontant: remiseMontant,
          total: sousTotal - remiseMontant,
          remisePourcentage: pourcentage,
        ),
      );
    }

    final montantDemande = (remiseDemandee as RemiseEnMontant).montant;
    if (montantDemande.estNegatif) {
      return const Echec<TotauxDeVente>(RemiseInvalide("la remise ne peut pas etre negative"));
    }
    if (montantDemande > sousTotal) {
      return const Echec<TotauxDeVente>(RemiseInvalide("la remise depasse le total de la vente"));
    }
    return Succes<TotauxDeVente>(
      TotauxDeVente(
        sousTotal: sousTotal,
        remiseMontant: montantDemande,
        total: sousTotal - montantDemande,
      ),
    );
  }
}
