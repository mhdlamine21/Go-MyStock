import "package:go_mystock/fonctionnalites/credit/domaine/depots/depot_de_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/temps/horloge.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

class GererLeCredit {
  GererLeCredit({
    required DepotDeCredit depot,
    required GenerateurDIdentifiants generateur,
    required Horloge horloge,
  }) : _depot = depot,
       _generateur = generateur,
       _horloge = horloge;

  final DepotDeCredit _depot;
  final GenerateurDIdentifiants _generateur;
  final Horloge _horloge;

  Future<Resultat<ClientCredit>> creerClient({
    required String boutiqueId,
    required String nom,
    required String telephone,
    required Montant plafondCredit,
  }) async {
    final nomPropre = nom.trim();
    final telPropre = telephone.trim();
    if (nomPropre.isEmpty) {
      return const Echec<ClientCredit>(ClientCreditInvalide("le nom du client est obligatoire"));
    }
    if (telPropre.isEmpty) {
      return const Echec<ClientCredit>(
        ClientCreditInvalide("le telephone du client est obligatoire"),
      );
    }
    if (plafondCredit.francs < 0) {
      return const Echec<ClientCredit>(
        ClientCreditInvalide("le plafond ne peut pas etre negatif"),
      );
    }
    final client = ClientCredit(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      nom: nomPropre,
      telephone: telPropre,
      plafondCredit: plafondCredit,
      creeLe: _horloge.maintenant().toUtc(),
    );
    await _depot.enregistrerClient(client);
    return Succes<ClientCredit>(client);
  }

  Future<Resultat<Dette>> enregistrerDette({
    required String boutiqueId,
    required String clientId,
    required Montant montant,
    required Role roleDemandeur,
    bool approuveParGerant = false,
    String? venteId,
    DateTime? echeance,
  }) async {
    if (montant.francs <= 0) {
      return const Echec<Dette>(MontantDetteInvalide("le montant doit etre superieur a zero"));
    }
    final client = await _depot.trouverClient(clientId);
    if (client == null || client.boutiqueId != boutiqueId) {
      return const Echec<Dette>(ClientCreditIntrouvable());
    }

    final soldeActuel = await calculerSoldeClient(clientId);
    final nouveauSolde = Montant(soldeActuel.francs + montant.francs);
    // 0 = aucun credit sans approbation du gerant
    final depassePlafond = estPlafondDepasse(
      plafond: client.plafondCredit,
      nouveauSolde: nouveauSolde,
      montantAjoute: montant,
    );
    final autorise = roleDemandeur == Role.gerant || approuveParGerant;

    if (depassePlafond && !autorise) {
      return Echec<Dette>(
        PlafondCreditDepasse(nouveauSolde: nouveauSolde, plafond: client.plafondCredit),
      );
    }

    final dette = Dette(
      id: _generateur.suivant(),
      boutiqueId: boutiqueId,
      clientId: clientId,
      venteId: venteId,
      montantInitial: montant,
      echeance: echeance?.toUtc(),
      statut: StatutDeDette.enCours,
      creeLe: _horloge.maintenant().toUtc(),
    );
    await _depot.enregistrerDette(dette);
    return Succes<Dette>(dette);
  }

  Future<Resultat<PaiementDette>> enregistrerPaiement({
    required String detteId,
    required Montant montant,
    required ModeDePaiement modeDePaiement,
    required String utilisateurId,
  }) async {
    if (montant.francs <= 0) {
      return const Echec<PaiementDette>(
        MontantPaiementInvalide("le paiement doit etre superieur a zero"),
      );
    }
    final dette = await _depot.trouverDette(detteId);
    if (dette == null) {
      return const Echec<PaiementDette>(DetteIntrouvable());
    }
    if (dette.statut == StatutDeDette.annulee) {
      return const Echec<PaiementDette>(DetteDejaAnnulee());
    }
    final client = await _depot.trouverClient(dette.clientId);
    if (client == null) {
      return const Echec<PaiementDette>(ClientCreditIntrouvable());
    }
    final paiements = await _depot.listerPaiements(detteId);
    final resume = ResumeDette(dette: dette, client: client, paiements: paiements);
    if (montant.francs > resume.soldeRestant.francs) {
      return const Echec<PaiementDette>(
        MontantPaiementInvalide("le paiement depasse le solde restant"),
      );
    }

    final paiement = PaiementDette(
      id: _generateur.suivant(),
      detteId: detteId,
      montant: montant,
      modeDePaiement: modeDePaiement,
      utilisateurId: utilisateurId,
      creeLe: _horloge.maintenant().toUtc(),
    );
    await _depot.enregistrerPaiement(paiement);
    return Succes<PaiementDette>(paiement);
  }

  Future<Resultat<void>> annulerDette({
    required String detteId,
    required String motif,
    required String annuleePar,
  }) async {
    final motifPropre = motif.trim();
    if (motifPropre.isEmpty) {
      return const Echec<void>(MotifAnnulationRequis());
    }
    final dette = await _depot.trouverDette(detteId);
    if (dette == null) {
      return const Echec<void>(DetteIntrouvable());
    }
    if (dette.statut == StatutDeDette.annulee) {
      return const Echec<void>(DetteDejaAnnulee());
    }
    await _depot.annulerDette(
      detteId: detteId,
      motif: motifPropre,
      annuleePar: annuleePar,
    );
    return const Succes<void>(null);
  }

  Future<Montant> calculerSoldeClient(String clientId) async {
    final client = await _depot.trouverClient(clientId);
    if (client == null) {
      return const Montant(0);
    }
    final dettes = await _depot.listerDettesDuClient(clientId);
    var total = 0;
    for (final dette in dettes) {
      final paiements = await _depot.listerPaiements(dette.id);
      final resume = ResumeDette(dette: dette, client: client, paiements: paiements);
      total += resume.soldeRestant.francs;
    }
    return Montant(total);
  }

  Future<List<ResumeClient>> listerResumesClients(String boutiqueId) async {
    final maintenant = _horloge.maintenant().toUtc();
    final clients = await _depot.listerClients(boutiqueId);
    final resultats = <ResumeClient>[];
    for (final client in clients) {
      final dettes = await _depot.listerDettesDuClient(client.id);
      final resumesDettes = <ResumeDette>[];
      for (final dette in dettes) {
        final paiements = await _depot.listerPaiements(dette.id);
        resumesDettes.add(ResumeDette(dette: dette, client: client, paiements: paiements));
      }
      resultats.add(ResumeClient(client: client, dettes: resumesDettes, maintenant: maintenant));
    }
    return resultats;
  }

  static bool estPlafondDepasse({
    required Montant plafond,
    required Montant nouveauSolde,
    required Montant montantAjoute,
  }) {
    if (montantAjoute.francs <= 0) {
      return false;
    }
    if (plafond.francs == 0) {
      return true;
    }
    return nouveauSolde.francs > plafond.francs;
  }

  static String normaliserTelephone(String telephone) {
    var chiffres = telephone.replaceAll(RegExp(r"[^0-9]"), "");
    if (chiffres.startsWith("221") && chiffres.length > 9) {
      chiffres = chiffres.substring(3);
    }
    return chiffres;
  }
}
