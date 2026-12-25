import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/montant.dart";

// une petite remise reste a la main du vendeur, une grosse demande l'accord d'un gerant
abstract final class PolitiqueDeRemise {
  static bool exigeApprobation({required Montant sousTotal, required Montant remiseMontant}) {
    if (sousTotal.francs <= 0) {
      return false;
    }
    final remiseEnCentiemes = remiseMontant.francs * POURCENTAGE_MAXIMUM;
    return remiseEnCentiemes > sousTotal.francs * PLAFOND_REMISE_SANS_APPROBATION;
  }
}
