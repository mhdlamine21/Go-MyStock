import "package:go_mystock/fonctionnalites/cloture/domaine/depots/depot_de_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/apercu_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/cloture_de_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/entites/erreurs_de_cloture.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/services/calculateur_de_rapports.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// le total attendu est toujours recalcule ici, jamais repris de l'ecran
// une cloture peut etre refaite : chaque cloture est gardee, la plus recente fait foi
class CloturerLaCaisse {
  CloturerLaCaisse({
    required DepotDeVentes depotDeVentes,
    required DepotDeClotures depotDeClotures,
    required Horloge horloge,
    required GenerateurDIdentifiants generateur,
  }) : _depotDeVentes = depotDeVentes,
       _depotDeClotures = depotDeClotures,
       _horloge = horloge,
       _generateur = generateur;

  final DepotDeVentes _depotDeVentes;
  final DepotDeClotures _depotDeClotures;
  final Horloge _horloge;
  final GenerateurDIdentifiants _generateur;

  Future<Resultat<ApercuDeCloture>> apercu({
    required String boutiqueId,
    required Role role,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.vendre)) {
      return const Echec<ApercuDeCloture>(PermissionRefusee("ce role ne cloture pas la caisse"));
    }
    return Succes<ApercuDeCloture>(await _calculerApercu(boutiqueId));
  }

  Future<ClotureDeCaisse?> derniereDuJour({required String boutiqueId}) {
    return _depotDeClotures.dernierePourLeJour(
      boutiqueId: boutiqueId,
      jour: _horloge.aujourdhui(),
    );
  }

  Future<Resultat<ClotureDeCaisse>> cloturer({
    required String boutiqueId,
    required String emplacementId,
    required String utilisateurId,
    required Role role,
    required Montant fondDeCaisse,
    required Montant especesComptees,
    String? note,
  }) async {
    if (!PolitiqueDePermissions.autorise(role, Permission.vendre)) {
      return const Echec<ClotureDeCaisse>(PermissionRefusee("ce role ne cloture pas la caisse"));
    }
    if (fondDeCaisse.estNegatif || especesComptees.estNegatif) {
      return const Echec<ClotureDeCaisse>(
        ClotureInvalide("les montants ne peuvent pas etre negatifs"),
      );
    }
    final apercu = await _calculerApercu(boutiqueId);
    final noteNettoyee = note?.trim();
    String? noteEnregistree;
    if (noteNettoyee != null && noteNettoyee.isNotEmpty) {
      noteEnregistree = noteNettoyee;
    }
    final cloture = ClotureDeCaisse(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      emplacementId: emplacementId,
      utilisateurId: utilisateurId,
      jour: apercu.jour,
      nombreDeVentes: apercu.nombreDeVentes,
      totalDesVentes: apercu.totalDesVentes,
      fondDeCaisse: fondDeCaisse,
      especesAttendues: apercu.especesAttendues(fondDeCaisse),
      especesComptees: especesComptees,
      creeLe: _horloge.maintenant(),
      note: noteEnregistree,
    );
    await _depotDeClotures.enregistrer(cloture);
    return Succes<ClotureDeCaisse>(cloture);
  }

  Future<ApercuDeCloture> _calculerApercu(String boutiqueId) async {
    final jour = _horloge.aujourdhui();
    // NOTE: le senegal est en utc sans heure d'ete : le jour local commence a minuit utc
    final debut = DateTime.utc(jour.annee, jour.mois, jour.jour);
    final fin = debut.add(const Duration(days: 1));
    final ventes = await _depotDeVentes.ventesDepuis(boutiqueId: boutiqueId, debut: debut);
    final rapport = CalculateurDeRapports.ventes(ventes: ventes, debut: debut, fin: fin);
    var especes = Montant.zero;
    for (final ligne in rapport.parMode) {
      if (ligne.mode == ModeDePaiement.especes) {
        especes = ligne.total;
      }
    }
    return ApercuDeCloture(
      jour: jour,
      nombreDeVentes: rapport.nombreDeVentes,
      totalDesVentes: rapport.total,
      parMode: rapport.parMode,
      especesDesVentes: especes,
      nombreAnnulees: rapport.nombreAnnulees,
      totalAnnule: rapport.totalAnnule,
    );
  }
}
