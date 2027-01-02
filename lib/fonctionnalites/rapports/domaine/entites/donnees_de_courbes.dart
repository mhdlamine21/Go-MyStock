import "package:meta/meta.dart";

@immutable
final class PointDeCourbe {
  const PointDeCourbe({required this.libelle, required this.valeur});

  final String libelle;
  final int valeur;
}

@immutable
final class ComparaisonDePrix {
  const ComparaisonDePrix({
    required this.produit,
    required this.prixAchat,
    required this.prixVente,
  });

  final String produit;
  final int prixAchat;
  final int prixVente;
}

@immutable
final class DonneesDeCourbes {
  const DonneesDeCourbes({
    required this.ventesParJour,
    required this.prixAchatVente,
    required this.pertesParMotif,
    required this.ventesParVendeur,
  });

  final List<PointDeCourbe> ventesParJour;
  final List<ComparaisonDePrix> prixAchatVente;
  final List<PointDeCourbe> pertesParMotif;
  final List<PointDeCourbe> ventesParVendeur;
}
