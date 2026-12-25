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

  // une piece s'affiche « 3 », un poids en grammes s'affiche « 1,5 kg » ou « 250 g »
  static String quantite(Quantite quantite, int diviseurDePrix) {
    final unites = quantite.unites;
    if (diviseurDePrix == 1) {
      return "$unites";
    }
    if (unites < 1000) {
      return "$unites g";
    }
    var texte = (unites / 1000).toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return "${texte.replaceAll(".", ",")} kg";
  }

  // « 3 × Lait 400 g, 1 × Sucre » : les deux premieres lignes puis le nombre restant
  static String resume(VenteConsultee vente) {
    final parties = <String>[];
    for (final ligne in vente.lignes.take(2)) {
      parties.add("${quantite(ligne.quantite, ligne.diviseurDePrix)} × ${ligne.libelle}");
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
