import "package:go_mystock/fonctionnalites/depenses/domaine/entites/depense.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// gere les depenses courantes de la boutique et calcule le benefice net :
// benefice net = marges - pertes - depenses
class GestionnaireDeDepenses {
  GestionnaireDeDepenses({required GenerateurDIdentifiants generateur})
    : _generateur = generateur;

  final GenerateurDIdentifiants _generateur;
  final List<Depense> _depenses = [];

  Resultat<Depense> ajouterDepense({
    required String boutiqueId,
    required Montant montant,
    required CategorieDepense categorie,
    required DateTime date,
    String? description,
  }) {
    if (montant.francs <= 0) {
      return const Echec<Depense>(
        DepenseInvalide("le montant d'une depense doit etre superieur a zero"),
      );
    }
    String? descriptionPropre;
    if (description != null && description.trim().isNotEmpty) {
      descriptionPropre = description.trim();
    }
    final depense = Depense(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      montant: montant,
      categorie: categorie,
      date: date.toUtc(),
      description: descriptionPropre,
    );
    _depenses.add(depense);
    return Succes<Depense>(depense);
  }

  Montant totalPour(String boutiqueId) {
    var total = 0;
    for (final depense in _depenses) {
      if (depense.boutiqueId == boutiqueId) {
        total += depense.montant.francs;
      }
    }
    return Montant(total);
  }

  Map<CategorieDepense, Montant> totalParCategorie(String boutiqueId) {
    final totaux = <CategorieDepense, int>{};
    for (final depense in _depenses) {
      if (depense.boutiqueId == boutiqueId) {
        totaux[depense.categorie] = (totaux[depense.categorie] ?? 0) + depense.montant.francs;
      }
    }
    return totaux.map((cle, valeur) => MapEntry(cle, Montant(valeur)));
  }

  static Montant calculerBeneficeNet({
    required Montant marges,
    required Montant pertes,
    required Montant depenses,
  }) {
    return Montant(marges.francs - pertes.francs - depenses.francs);
  }
}
