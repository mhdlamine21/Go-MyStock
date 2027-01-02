import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/erreurs_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/services/validation_de_produit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class CreerProduit {
  CreerProduit({
    required DepotDeProduits depotDeProduits,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeProduits = depotDeProduits,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeProduits _depotDeProduits;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  // rend l'identifiant de la declinaison, celui que la caisse et le stock utilisent
  Future<Resultat<String>> executer(DemandeDeProduit demande) async {
    if (!PolitiqueDePermissions.autorise(demande.role, Permission.creerOuModifierProduit)) {
      return const Echec<String>(PermissionRefusee("ce role ne peut pas creer de produit"));
    }
    final nom = demande.nom.trim();
    final seuil = demande.seuilDAlerte;
    final categorie = ValidationDeProduit.nettoyer(demande.categorie);
    final erreurDeValidation = ValidationDeProduit.verifier(
      nom: nom,
      prixDeVente: demande.prixDeVente,
      seuilDAlerte: seuil,
      categorie: categorie,
    );
    if (erreurDeValidation != null) {
      return Echec<String>(erreurDeValidation);
    }
    final codeBarres = ValidationDeProduit.nettoyer(demande.codeBarres);
    if (codeBarres != null) {
      final existe = await _depotDeProduits.codeBarresExiste(
        boutiqueId: demande.boutiqueId,
        codeBarres: codeBarres,
      );
      if (existe) {
        return const Echec<String>(
          CodeBarresDejaUtilise("ce code-barres appartient deja a un produit"),
        );
      }
    }

    final declinaisonId = _generateur.suivant();
    await _depotDeProduits.creerProduitSimple(
      produitId: _generateur.suivant(),
      declinaisonId: declinaisonId,
      boutiqueId: demande.boutiqueId,
      nom: nom,
      unite: demande.unite,
      prixDeVente: demande.prixDeVente,
      creeLe: _horloge.maintenant(),
      categorie: categorie,
      codeBarres: codeBarres,
      seuilDAlerte: seuil,
      auteurId: demande.auteurId,
      cheminPhoto: ValidationDeProduit.nettoyer(demande.cheminPhoto),
    );
    return Succes<String>(declinaisonId);
  }
}
