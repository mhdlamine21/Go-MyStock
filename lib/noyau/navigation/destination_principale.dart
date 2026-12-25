import "package:go_mystock/noyau/composants/nom_icone.dart";

// l'ordre est celui de la barre basse : la vente est au centre, accessible au pouce
enum DestinationPrincipale {
  accueil("Accueil", NomIcone.accueil),
  stock("Stock", NomIcone.produits),
  vente("Vente", NomIcone.vente),
  alertes("Alertes", NomIcone.alertes),
  menu("Menu", NomIcone.profil);

  const DestinationPrincipale(this.libelle, this.icone);

  final String libelle;
  final NomIcone icone;

  bool get estLaVente => this == DestinationPrincipale.vente;
}
