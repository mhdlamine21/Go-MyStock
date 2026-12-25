import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/creer_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/entites/produit_a_importer.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/services/preparateur_d_import.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// l'import passe par la creation de produit : memes regles, memes controles de code-barres
// une ligne refusee est comptee et signalee, elle n'annule pas les autres
class ImporterProduits {
  ImporterProduits({required CreerProduit creerProduit}) : _creerProduit = creerProduit;

  final CreerProduit _creerProduit;

  Resultat<ApercuDImport> apercu({required String texte, required Role role}) {
    if (!PolitiqueDePermissions.autorise(role, Permission.creerOuModifierProduit)) {
      return const Echec<ApercuDImport>(PermissionRefusee("ce role ne peut pas importer"));
    }
    return PreparateurDImport.preparer(texte);
  }

  Future<Resultat<BilanDImport>> importer({
    required String boutiqueId,
    required Role role,
    required List<ProduitAImporter> produits,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.creerOuModifierProduit)) {
      return const Echec<BilanDImport>(PermissionRefusee("ce role ne peut pas importer"));
    }
    var nombreCrees = 0;
    final erreurs = <ErreurDeLigneImport>[];
    for (final produit in produits) {
      final resultat = await _creerProduit.executer(
        DemandeDeProduit(
          boutiqueId: boutiqueId,
          role: role,
          nom: produit.nom,
          unite: produit.unite,
          prixDeVente: produit.prixDeVente,
          categorie: produit.categorie,
          codeBarres: produit.codeBarres,
          seuilDAlerte: produit.seuilDAlerte,
        ),
      );
      final erreur = resultat.erreurOuNull;
      if (erreur == null) {
        nombreCrees += 1;
        continue;
      }
      erreurs.add(ErreurDeLigneImport(numeroDeLigne: produit.numeroDeLigne, code: erreur.code));
    }
    return Succes<BilanDImport>(BilanDImport(nombreCrees: nombreCrees, erreurs: erreurs));
  }
}
