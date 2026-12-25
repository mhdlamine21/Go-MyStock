import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/periode_de_rapport.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/types/montant.dart";

@immutable
final class VentesParMode {
  const VentesParMode({required this.mode, required this.nombre, required this.total});

  final ModeDePaiement mode;
  final int nombre;
  final Montant total;
}

@immutable
final class RapportDeVentes {
  const RapportDeVentes({
    required this.nombreDeVentes,
    required this.total,
    required this.panierMoyen,
    required this.nombreAnnulees,
    required this.totalAnnule,
    required this.parMode,
  });

  // seules les ventes validees comptent dans le total
  final int nombreDeVentes;
  final Montant total;
  final Montant panierMoyen;
  final int nombreAnnulees;
  final Montant totalAnnule;
  final List<VentesParMode> parMode;
}

@immutable
final class PerteParMotif {
  const PerteParMotif({required this.motif, required this.nombreDeSorties, this.valeurDAchat});

  final String motif;
  final int nombreDeSorties;

  // null pour un role qui ne voit pas les prix d'achat
  final Montant? valeurDAchat;
}

@immutable
final class RapportDePertes {
  const RapportDePertes({
    required this.lignes,
    required this.nombreDeSorties,
    required this.coutsIncomplets,
    this.valeurTotale,
  });

  final List<PerteParMotif> lignes;
  final int nombreDeSorties;
  final Montant? valeurTotale;

  // des sorties n'ont pas de prix d'achat connu : la valeur est sous-estimee
  final bool coutsIncomplets;
}

// chaque partie est null quand le role n'a pas le droit de la voir
@immutable
final class RapportDeBoutique {
  const RapportDeBoutique({required this.periode, this.ventes, this.pertes});

  final PeriodeDeRapport periode;
  final RapportDeVentes? ventes;
  final RapportDePertes? pertes;
}
