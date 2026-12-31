import "package:go_mystock/fonctionnalites/achats/domaine/entites/achat.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// enregistre un achat fournisseur multi-lots, calcule les couts unitaires nets avec freinte,
// trace la dette fournisseur et l'historique des prix d'achat par produit
class GestionnaireDAchats {
  GestionnaireDAchats({
    required GenerateurDIdentifiants generateur,
    required Horloge horloge,
  }) : _generateur = generateur,
       _horloge = horloge;

  final GenerateurDIdentifiants _generateur;
  final Horloge _horloge;

  final List<EntreeHistoriquePrixAchat> _historique = [];

  Resultat<AchatEnregistre> enregistrerAchat({
    required String boutiqueId,
    required Fournisseur fournisseur,
    required List<LigneDAchat> lignes,
    required ModeDeReglementAchat modeDeReglement,
    Montant montantPaye = const Montant(0),
  }) {
    if (fournisseur.nom.trim().isEmpty) {
      return const Echec<AchatEnregistre>(AchatInvalide("le nom du fournisseur est obligatoire"));
    }
    if (lignes.isEmpty) {
      return const Echec<AchatEnregistre>(
        AchatInvalide("un achat contient au moins une ligne"),
      );
    }

    final maintenant = _horloge.maintenant().toUtc();
    final lotsCrees = <EntreeCoutLot>[];
    final entreesHistorique = <EntreeHistoriquePrixAchat>[];
    var total = 0;

    for (final ligne in lignes) {
      if (ligne.coutTotal.francs < 0) {
        return const Echec<AchatEnregistre>(
          AchatInvalide("le cout total ne peut pas etre negatif"),
        );
      }
      if (ligne.perteFreinte < 0) {
        return const Echec<AchatEnregistre>(
          AchatInvalide("la perte (freinte) ne peut pas etre negative"),
        );
      }
      if (ligne.quantiteNet <= 0) {
        return const Echec<AchatEnregistre>(
          AchatInvalide("la quantite restante apres perte doit etre positive"),
        );
      }
      if (ligne.diviseurDePrix <= 0) {
        return const Echec<AchatEnregistre>(
          AchatInvalide("le diviseur de prix doit etre positif"),
        );
      }

      final coutUnitaire = ligne.coutUnitaireNet;
      lotsCrees.add(
        EntreeCoutLot(
          lotId: _generateur.suivant(),
          declinaisonId: ligne.declinaisonId,
          numeroDeLot: ligne.numeroDeLot,
          quantiteStockable: ligne.quantiteNet,
          coutUnitaire: coutUnitaire,
          datePeremption: ligne.datePeremption,
        ),
      );
      final entree = EntreeHistoriquePrixAchat(
        declinaisonId: ligne.declinaisonId,
        fournisseurId: fournisseur.id,
        coutUnitaire: coutUnitaire,
        dateAchat: maintenant,
      );
      entreesHistorique.add(entree);
      total += ligne.coutTotal.francs;
    }

    var dette = 0;
    if (modeDeReglement == ModeDeReglementAchat.credit) {
      if (montantPaye.francs < 0 || montantPaye.francs > total) {
        return const Echec<AchatEnregistre>(
          AchatInvalide("le montant paye doit etre compris entre 0 et le total"),
        );
      }
      dette = total - montantPaye.francs;
    }

    _historique.addAll(entreesHistorique);

    return Succes<AchatEnregistre>(
      AchatEnregistre(
        id: _generateur.suivant(),
        boutiqueId: boutiqueId,
        fournisseur: fournisseur,
        lotsCrees: lotsCrees,
        historiquePrix: entreesHistorique,
        totalAchat: Montant(total),
        detteFournisseur: Montant(dette),
        modeDeReglement: modeDeReglement,
        dateAchat: maintenant,
      ),
    );
  }

  List<EntreeHistoriquePrixAchat> historiquePour(String declinaisonId) {
    return _historique.where((entree) => entree.declinaisonId == declinaisonId).toList();
  }
}
