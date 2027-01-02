import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

enum TypeDonneeExport {
  produits("Produits ajoutés", "Produits"),
  entreesStock("Entrées de stock", "Entrees_stock"),
  changementsPrix("Changements de prix", "Changements_prix"),
  ventes("Ventes", "Ventes"),
  benefices("Bénéfices", "Benefices"),
  pertes("Pertes", "Pertes"),
  dettes("Dettes Lebalma", "Dettes"),
  paiements("Paiements de dettes", "Paiements"),
  inventaires("Inventaires", "Inventaires");

  const TypeDonneeExport(this.libelle, this.nomFeuille);

  final String libelle;
  final String nomFeuille;
}

@immutable
final class FiltresExportExcel {
  const FiltresExportExcel({
    required this.types,
    required this.debut,
    required this.fin,
    this.utilisateurId,
    this.utilisateurNom,
    this.categorie,
    this.clientNom,
  });

  final Set<TypeDonneeExport> types;
  final DateCalendaire debut;
  final DateCalendaire fin;
  final String? utilisateurId;
  final String? utilisateurNom;
  final String? categorie;
  final String? clientNom;

  String resumeTexte() {
    final parties = <String>[
      "Période : ${debut.formaterFrancais()} au ${fin.formaterFrancais()}",
    ];
    if (utilisateurNom != null && utilisateurNom!.trim().isNotEmpty) {
      parties.add("Personne : ${utilisateurNom!.trim()}");
    } else {
      parties.add("Personne : Toutes");
    }
    if (categorie != null && categorie!.trim().isNotEmpty) {
      parties.add("Catégorie : ${categorie!.trim()}");
    } else {
      parties.add("Catégorie : Toutes");
    }
    if (clientNom != null && clientNom!.trim().isNotEmpty) {
      parties.add("Client : ${clientNom!.trim()}");
    } else {
      parties.add("Client : Tous");
    }
    return parties.join(" | ");
  }
}

sealed class CelluleExport {
  const CelluleExport();
}

final class CelluleTexte extends CelluleExport {
  const CelluleTexte(this.valeur);
  final String valeur;
}

final class CelluleNombre extends CelluleExport {
  const CelluleNombre(this.valeur);
  final num valeur;
}

final class CelluleDate extends CelluleExport {
  const CelluleDate(this.valeur);
  final DateTime valeur;
}

@immutable
final class FeuilleExport {
  const FeuilleExport({
    required this.nom,
    required this.titre,
    required this.resumeFiltres,
    required this.entetes,
    required this.lignes,
    this.ligneTotal,
  });

  final String nom;
  final String titre;
  final String resumeFiltres;
  final List<String> entetes;
  final List<List<CelluleExport>> lignes;
  final List<CelluleExport>? ligneTotal;
}

// neutralise l'injection de formules Excel : =, +, - ou @ restent du texte
String protegerTexteExcel(String texte) {
  if (texte.isEmpty) {
    return "";
  }
  final premier = texte[0];
  if (premier == "=" || premier == "+" || premier == "-" || premier == "@") {
    return "'$texte";
  }
  return texte;
}

// regle metier : seul le gerant peut exporter les donnees de la boutique en Excel
bool estAutoriseExportExcel(Role role) {
  return role == Role.gerant;
}
