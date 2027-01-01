import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/types/quantite.dart";

abstract final class FormatageDHistorique {
  // NOTE: le senegal est en utc sans heure d'ete, l'heure utc est l'heure locale
  static String heure(DateTime instant) {
    final utc = instant.toUtc();
    final heures = utc.hour.toString().padLeft(2, "0");
    final minutes = utc.minute.toString().padLeft(2, "0");
    return "$heures:$minutes";
  }

  static String quantite(Quantite quantite, int diviseurDePrix, [UniteDeBase? unite]) {
    if (diviseurDePrix == 1) {
      return "${quantite.unites}";
    }
    return FormatageDeStock.quantite(quantite, unite ?? UniteDeBase.gramme);
  }

  // « 3 × Lait 400 g, 1 × Sucre » : les deux premieres lignes puis le nombre restant
  static String resume(VenteConsultee vente) {
    final parties = <String>[];
    for (final ligne in vente.lignes.take(2)) {
      parties.add(
        "${quantite(ligne.quantite, ligne.diviseurDePrix, ligne.unite)} × ${ligne.libelle}",
      );
    }
    final reste = vente.lignes.length - parties.length;
    var texte = parties.join(", ");
    if (reste > 0) {
      var pluriel = "";
      if (reste > 1) {
        pluriel = "s";
      }
      texte = "$texte, +$reste autre$pluriel";
    }
    return texte;
  }
}
