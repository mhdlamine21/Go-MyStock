import "package:go_mystock/noyau/types/erreur_metier.dart";

final class PermissionRefusee extends ErreurMetier {
  const PermissionRefusee(String message) : super("permission_refusee", message);
}

final class PanierInvalide extends ErreurMetier {
  const PanierInvalide(String message) : super("panier_invalide", message);
}

final class RemiseInvalide extends ErreurMetier {
  const RemiseInvalide(String message) : super("remise_invalide", message);
}

// au-dela du plafond, le code d'un gerant doit approuver la remise
final class RemiseAuDessusDuPlafond extends ErreurMetier {
  const RemiseAuDessusDuPlafond()
    : super(
        "remise_au_dessus_du_plafond",
        "cette remise depasse le plafond, un gerant doit l'approuver",
      );
}

final class DerogationInvalide extends ErreurMetier {
  const DerogationInvalide(String message) : super("derogation_invalide", message);
}

// le stock valide ne suffit pas et du stock expire existe : seul le gerant peut le vendre
final class VenteBloqueeParPeremption extends ErreurMetier {
  const VenteBloqueeParPeremption(String message)
    : super("vente_bloquee_par_peremption", message);
}

final class VenteIntrouvable extends ErreurMetier {
  const VenteIntrouvable() : super("vente_introuvable", "cette vente n'existe pas");
}

final class VenteDejaAnnulee extends ErreurMetier {
  const VenteDejaAnnulee() : super("vente_deja_annulee", "cette vente est deja annulee");
}

final class AnnulationInvalide extends ErreurMetier {
  const AnnulationInvalide(String message) : super("annulation_invalide", message);
}

final class PrixSousLeMinimum extends ErreurMetier {
  const PrixSousLeMinimum()
    : super("prix_sous_le_minimum", "ce prix est sous le minimum, un gerant doit l'approuver");
}

final class VenteAuDelaDuStock extends ErreurMetier {
  const VenteAuDelaDuStock()
    : super("vente_au_dela_du_stock", "stock insuffisant, un gerant doit approuver la vente");
}
