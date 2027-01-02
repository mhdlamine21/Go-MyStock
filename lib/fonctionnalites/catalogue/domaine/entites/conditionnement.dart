import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";

enum ModeDeVenteProduit {
  detail("Au détail"),
  gros("En gros"),
  lesDeux("Les deux");

  const ModeDeVenteProduit(this.libelle);

  final String libelle;
}

@immutable
final class ModeleConditionnement {
  const ModeleConditionnement({required this.nom, required this.quantiteEnBase});

  final String nom;
  final int quantiteEnBase;
}

@immutable
final class Conditionnement {
  const Conditionnement({
    required this.id,
    required this.declinaisonId,
    required this.nom,
    required this.quantiteEnBase,
    this.prixDeVente,
  });

  final String id;
  final String declinaisonId;
  final String nom;
  final int quantiteEnBase;
  // prix de vente propre a cet emballage (facultatif)
  final int? prixDeVente;

  // modeles prets a toucher selon le type de produit
  static List<ModeleConditionnement> modelesPour(UniteDeBase unite) {
    switch (unite) {
      case UniteDeBase.gramme:
        return const [
          ModeleConditionnement(nom: "sac", quantiteEnBase: 25000),
          ModeleConditionnement(nom: "sac", quantiteEnBase: 50000),
        ];
      case UniteDeBase.piece:
        return const [
          ModeleConditionnement(nom: "carton", quantiteEnBase: 6),
          ModeleConditionnement(nom: "carton", quantiteEnBase: 12),
          ModeleConditionnement(nom: "carton", quantiteEnBase: 24),
        ];
      case UniteDeBase.millilitre:
        return const [
          ModeleConditionnement(nom: "bidon", quantiteEnBase: 5000),
          ModeleConditionnement(nom: "bidon", quantiteEnBase: 20000),
        ];
      case UniteDeBase.centimetre:
        return const [
          ModeleConditionnement(nom: "rouleau", quantiteEnBase: 5000),
        ];
    }
  }

  // convertit un nombre de sacs/cartons en unites de base (le stock reste en base)
  int versUnitesDeBase(int nombre) {
    return nombre * quantiteEnBase;
  }

  // ex. "12 sacs et 15 kg" ; vendre au detail entame un sac sans manipulation
  static String formaterStock({
    required int stockEnBase,
    required UniteDeBase unite,
    required List<Conditionnement> emballages,
  }) {
    if (emballages.isEmpty || stockEnBase <= 0) {
      return _formaterReste(stockEnBase, unite);
    }
    final tries = List<Conditionnement>.from(emballages)
      ..sort((a, b) => b.quantiteEnBase.compareTo(a.quantiteEnBase));
    final principal = tries.first;
    if (principal.quantiteEnBase <= 0 || stockEnBase < principal.quantiteEnBase) {
      return _formaterReste(stockEnBase, unite);
    }
    final nombre = stockEnBase ~/ principal.quantiteEnBase;
    final reste = stockEnBase % principal.quantiteEnBase;
    var nomEmb = principal.nom;
    if (nombre > 1 && !nomEmb.endsWith("s")) {
      nomEmb = "${nomEmb}s";
    }
    if (reste == 0) {
      return "$nombre $nomEmb";
    }
    return "$nombre $nomEmb et ${_formaterReste(reste, unite)}";
  }

  static String _formaterReste(int unites, UniteDeBase unite) {
    if (unite == UniteDeBase.piece) {
      var mot = "pièce";
      if (unites.abs() > 1) {
        mot = "pièces";
      }
      return "$unites $mot";
    }
    final facteur = unite.diviseurDePrix;
    if (unites.abs() < facteur) {
      return "$unites ${unite.petitSymbole}";
    }
    var texte = (unites / facteur).toStringAsFixed(3);
    while (texte.endsWith("0")) {
      texte = texte.substring(0, texte.length - 1);
    }
    if (texte.endsWith(".")) {
      texte = texte.substring(0, texte.length - 1);
    }
    return "${texte.replaceAll(".", ",")} ${unite.uniteDePrix.symbole}";
  }

  String libelleComplet(UniteDeBase unite) {
    String base;
    if (unite == UniteDeBase.piece) {
      var mot = "pièce";
      if (quantiteEnBase > 1) {
        mot = "pièces";
      }
      base = "1 $nom = $quantiteEnBase $mot";
    } else {
      final facteur = unite.diviseurDePrix;
      if (quantiteEnBase % facteur == 0) {
        base = "1 $nom = ${quantiteEnBase ~/ facteur} ${unite.uniteDePrix.symbole}";
      } else {
        base = "1 $nom = $quantiteEnBase ${unite.petitSymbole}";
      }
    }
    final prix = prixDeVente;
    if (prix != null && prix > 0) {
      return "$base · $prix F";
    }
    return base;
  }
}
