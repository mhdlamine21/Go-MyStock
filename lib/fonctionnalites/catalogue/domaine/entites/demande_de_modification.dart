import "package:meta/meta.dart";

import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";

// l'unite ne change jamais : le stock est compte dans cette unite depuis le premier mouvement
@immutable
final class DemandeDeModification {
  const DemandeDeModification({
    required this.declinaisonId,
    required this.boutiqueId,
    required this.role,
    required this.nom,
    required this.prixDeVente,
    this.prixMinimum,
    this.categorie,
    this.codeBarres,
    this.seuilDAlerte,
    this.auteurId,
    this.cheminPhoto,
  });

  final String declinaisonId;
  final String boutiqueId;
  final Role role;
  final String nom;
  final Montant prixDeVente;
  final Montant? prixMinimum;
  final String? categorie;
  final String? codeBarres;

  // en unites de base, null pour retirer le seuil
  final int? seuilDAlerte;

  // utilisateur qui modifie le produit
  final String? auteurId;
  final String? cheminPhoto;
}
