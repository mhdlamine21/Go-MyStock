import "package:meta/meta.dart";

// six types d'actions tracees dans le journal du gerant
enum TypeDEntreeJournal {
  produitAjoute("Produit ajouté"),
  prixChange("Prix changé"),
  entreeDeStock("Entrée de stock"),
  vente("Vente"),
  perte("Perte"),
  paiement("Paiement");

  const TypeDEntreeJournal(this.libelle);

  final String libelle;
}

@immutable
final class EntreeDeJournal {
  const EntreeDeJournal({
    required this.id,
    required this.type,
    required this.horodatage,
    required this.personne,
    required this.libelle,
    required this.detail,
    this.utilisateurId,
  });

  final String id;
  final TypeDEntreeJournal type;
  final DateTime horodatage;

  // null quand la table d'origine ne stocke pas l'auteur
  final String? utilisateurId;
  final String personne;
  final String libelle;
  final String detail;
}

@immutable
final class PersonneDuJournal {
  const PersonneDuJournal({required this.id, required this.nom});

  final String id;
  final String nom;
}

@immutable
final class FiltreDeJournal {
  const FiltreDeJournal({
    this.type,
    this.debut,
    this.fin,
    this.utilisateurId,
  });

  final TypeDEntreeJournal? type;
  final DateTime? debut;
  final DateTime? fin;
  final String? utilisateurId;
}

abstract final class FiltreJournal {
  static List<EntreeDeJournal> filtrer(
    List<EntreeDeJournal> entrees,
    FiltreDeJournal filtre,
  ) {
    final resultat = <EntreeDeJournal>[];
    for (final entree in entrees) {
      if (filtre.type != null && entree.type != filtre.type) {
        continue;
      }
      if (filtre.debut != null && entree.horodatage.isBefore(filtre.debut!)) {
        continue;
      }
      if (filtre.fin != null && entree.horodatage.isAfter(filtre.fin!)) {
        continue;
      }
      if (filtre.utilisateurId != null && entree.utilisateurId != filtre.utilisateurId) {
        continue;
      }
      resultat.add(entree);
    }
    resultat.sort((a, b) => b.horodatage.compareTo(a.horodatage));
    return resultat;
  }
}
