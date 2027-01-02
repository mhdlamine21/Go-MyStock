import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/depots/depot_de_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/services/calculateur_encaissement_credit.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/resultat.dart";

@immutable
final class ResultatEncaissementCredit {
  const ResultatEncaissementCredit({
    required this.calcul,
    this.client,
    this.dette,
  });

  final CalculEncaissement calcul;
  final ClientCredit? client;
  // null si tout est paye comptant ; une seule dette liee a la vente sinon
  final Dette? dette;
}

// gere la partie credit d'un encaissement : client obligatoire, plafond verifie,
// une seule dette liee a la vente (rien n'est efface)
class EncaisserAvecCredit {
  EncaisserAvecCredit({
    required DepotDeCredit depot,
    required GererLeCredit gererLeCredit,
  }) : _depot = depot,
       _gererLeCredit = gererLeCredit;

  final DepotDeCredit _depot;
  final GererLeCredit _gererLeCredit;

  Future<Resultat<ResultatEncaissementCredit>> verifierOuCreerDette({
    required String boutiqueId,
    required String venteId,
    required Montant total,
    required Montant montantRecu,
    required List<LigneAEncaisser> lignes,
    required Role roleDemandeur,
    List<String> idsPrioritaires = const [],
    String? clientNom,
    String? clientTelephone,
    Montant plafondNouveauClient = const Montant(0),
    bool approuveParGerant = false,
    DateTime? echeance,
  }) async {
    final calcul = CalculateurEncaissementCredit.calculer(
      total: total,
      montantRecu: montantRecu,
      lignes: lignes,
      idsPrioritaires: idsPrioritaires,
    );

    if (!calcul.aUnResteAPayer) {
      return Succes<ResultatEncaissementCredit>(
        ResultatEncaissementCredit(calcul: calcul),
      );
    }

    final nomPropre = (clientNom ?? "").trim();
    final telPropre = (clientTelephone ?? "").trim();
    if (nomPropre.isEmpty) {
      return const Echec<ResultatEncaissementCredit>(
        ClientCreditInvalide("le nom du client est obligatoire pour un credit"),
      );
    }
    if (telPropre.isEmpty) {
      return const Echec<ResultatEncaissementCredit>(
        ClientCreditInvalide("le telephone du client est obligatoire pour un credit"),
      );
    }

    // cherche un client existant par telephone dans la boutique, sinon le cree
    ClientCredit? client = await _trouverParTelephone(boutiqueId, telPropre);
    if (client == null) {
      final creation = await _gererLeCredit.creerClient(
        boutiqueId: boutiqueId,
        nom: nomPropre,
        telephone: telPropre,
        plafondCredit: plafondNouveauClient,
      );
      final erreurClient = creation.erreurOuNull;
      if (erreurClient != null) {
        return Echec<ResultatEncaissementCredit>(erreurClient);
      }
      client = creation.valeurOuNull!;
    }

    final resultatDette = await _gererLeCredit.enregistrerDette(
      boutiqueId: boutiqueId,
      clientId: client.id,
      montant: calcul.resteAPayer,
      roleDemandeur: roleDemandeur,
      approuveParGerant: approuveParGerant,
      venteId: venteId,
      echeance: echeance,
    );
    final erreurDette = resultatDette.erreurOuNull;
    if (erreurDette != null) {
      return Echec<ResultatEncaissementCredit>(erreurDette);
    }

    return Succes<ResultatEncaissementCredit>(
      ResultatEncaissementCredit(
        calcul: calcul,
        client: client,
        dette: resultatDette.valeurOuNull,
      ),
    );
  }

  Future<ClientCredit?> _trouverParTelephone(String boutiqueId, String telephone) async {
    final clients = await _depot.listerClients(boutiqueId);
    for (final client in clients) {
      if (client.telephone.trim() == telephone) {
        return client;
      }
    }
    return null;
  }
}
