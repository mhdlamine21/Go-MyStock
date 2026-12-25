import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/article_de_caisse.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/panier.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";

@immutable
final class EtatDeCaisse {
  const EtatDeCaisse({
    this.panier = const Panier(),
    this.texteRecherche = "",
    this.resultats = const [],
    this.estEnEnregistrement = false,
    this.messageDErreur,
    this.derniereVente,
  });

  final Panier panier;
  final String texteRecherche;
  final List<ArticleDeCaisse> resultats;
  final bool estEnEnregistrement;
  final String? messageDErreur;

  // gardee jusqu'a la prochaine vente pour afficher la confirmation
  final ResumeDeVente? derniereVente;

  EtatDeCaisse copier({
    Panier? panier,
    String? texteRecherche,
    List<ArticleDeCaisse>? resultats,
    bool? estEnEnregistrement,
    String? messageDErreur,
    bool effacerErreur = false,
    ResumeDeVente? derniereVente,
    bool effacerDerniereVente = false,
  }) {
    var erreur = messageDErreur ?? this.messageDErreur;
    if (effacerErreur) {
      erreur = null;
    }
    var vente = derniereVente ?? this.derniereVente;
    if (effacerDerniereVente) {
      vente = null;
    }
    return EtatDeCaisse(
      panier: panier ?? this.panier,
      texteRecherche: texteRecherche ?? this.texteRecherche,
      resultats: resultats ?? this.resultats,
      estEnEnregistrement: estEnEnregistrement ?? this.estEnEnregistrement,
      messageDErreur: erreur,
      derniereVente: vente,
    );
  }
}
