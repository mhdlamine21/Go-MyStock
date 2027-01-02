import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_modification.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/services/validation_de_produit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// les ventes deja faites gardent le prix qu'elles ont enregistre : changer un prix est sans risque
class ModifierProduit {
  ModifierProduit({required DepotDeProduits depotDeProduits, required Horloge horloge})
    : _depotDeProduits = depotDeProduits,
      _horloge = horloge;

  final DepotDeProduits _depotDeProduits;
  final Horloge _horloge;

  Future<Resultat<void>> executer(DemandeDeModification demande) async {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.creerOuModifierProduit)) {
      return const Echec<void>(PermissionRefusee("ce role ne peut pas modifier de produit"));
    }
    final nom = demande.nom.trim();
    final categorie = ValidationDeProduit.nettoyer(demande.categorie);
    final erreurDeValidation = ValidationDeProduit.verifier(
      nom: nom,
      prixDeVente: demande.prixDeVente,
      seuilDAlerte: demande.seuilDAlerte,
      categorie: categorie,
    );
    if (erreurDeValidation != null) {
      return Echec<void>(erreurDeValidation);
    }

    final minimum = demande.prixMinimum;
    if (minimum != null && (!minimum.estPositif || minimum.francs > demande.prixDeVente.francs)) {
      return const Echec<void>(
        ProduitInvalide("le prix minimum doit etre entre 1 et le prix souhaite"),
      );
    }

    final fiche = await _depotDeProduits.trouverFiche(demande.declinaisonId);
    if (fiche == null || fiche.boutiqueId != demande.boutiqueId) {
      return const Echec<void>(ProduitInconnu());
    }

    final codeBarres = ValidationDeProduit.nettoyer(demande.codeBarres);
    if (codeBarres != null) {
      final prisParUnAutre = await _depotDeProduits.codeBarresPrisParUnAutre(
        boutiqueId: demande.boutiqueId,
        codeBarres: codeBarres,
        declinaisonId: demande.declinaisonId,
      );
      if (prisParUnAutre) {
        return const Echec<void>(
          CodeBarresDejaUtilise("ce code-barres appartient deja a un autre produit"),
        );
      }
    }

    await _depotDeProduits.modifierProduitSimple(
      declinaisonId: demande.declinaisonId,
      nom: nom,
      prixDeVente: demande.prixDeVente,
      prixMinimum: demande.prixMinimum,
      modifieLe: _horloge.maintenant(),
      categorie: categorie,
      codeBarres: codeBarres,
      seuilDAlerte: demande.seuilDAlerte,
      auteurId: demande.auteurId,
      cheminPhoto: ValidationDeProduit.nettoyer(demande.cheminPhoto),
    );
    return const Succes<void>(null);
  }
}
