import "package:go_mystock/fonctionnalites/stock/domaine/services/politique_peremption.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/situation_de_boutique.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/entites/tableau_de_bord.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";

// transforme la situation brute en liste de choses a faire, la plus urgente d'abord
abstract final class GenerateurDeTableauDeBord {
  static const Set<NiveauPeremption> NIVEAUX_EXPOSES = {
    NiveauPeremption.expire,
    NiveauPeremption.jours3,
    NiveauPeremption.jours7,
    NiveauPeremption.jours15,
    NiveauPeremption.jours30,
  };

  static TableauDeBord generer({
    required SituationDeBoutique situation,
    required DateCalendaire aujourdhui,
    required bool peutVoirLesCouts,
  }) {
    final groupes = <TypeDeTache, _Groupe>{};
    for (final type in TypeDeTache.values) {
      groupes[type] = _Groupe();
    }

    var perteExposee = Montant.zero;
    var coutsIncomplets = false;
    var nombreDeProduitsEnStock = 0;

    for (final declinaison in situation.declinaisons) {
      if (declinaison.stockTotal.estPositive) {
        nombreDeProduitsEnStock += 1;
      }
      _classerLesLots(
        declinaison: declinaison,
        aujourdhui: aujourdhui,
        groupes: groupes,
        peutVoirLesCouts: peutVoirLesCouts,
        surPerte: (montant) => perteExposee = perteExposee + montant,
        surCoutManquant: () => coutsIncomplets = true,
      );
      _classerLeStock(declinaison, groupes);
    }

    _classerLesCodesEnDouble(situation, groupes);

    final libelles = <String, String>{};
    for (final declinaison in situation.declinaisons) {
      libelles[declinaison.declinaisonId] = declinaison.libelle;
    }

    final taches = <TacheDuJour>[];
    for (final type in TypeDeTache.values) {
      final groupe = groupes[type]!;
      if (groupe.declinaisonIds.isEmpty) {
        continue;
      }
      var perte = groupe.perte;
      if (!peutVoirLesCouts) {
        perte = null;
      }
      taches.add(
        TacheDuJour(
          type: type,
          declinaisonIds: List<String>.unmodifiable(groupe.declinaisonIds),
          lots: List<AlerteDeLot>.unmodifiable(groupe.lots),
          perteEstimee: perte,
        ),
      );
    }

    var nombreDAlertes = 0;
    for (final tache in taches) {
      nombreDAlertes += tache.nombre;
    }

    Montant? perteAffichee;
    if (peutVoirLesCouts) {
      perteAffichee = perteExposee;
    }
    return TableauDeBord(
      indicateurs: IndicateursDuJour(
        ventesDuJour: situation.ventesDuJour,
        nombreDeVentes: situation.nombreDeVentesDuJour,
        nombreDeProduitsEnStock: nombreDeProduitsEnStock,
        nombreDAlertes: nombreDAlertes,
      ),
      taches: taches,
      perteExposee: perteAffichee,
      coutsIncomplets: coutsIncomplets && peutVoirLesCouts,
      libelles: Map<String, String>.unmodifiable(libelles),
    );
  }

  // le meme code sur deux produits : la caisse ne sait plus lequel scanner, le gerant tranche
  static void _classerLesCodesEnDouble(
    SituationDeBoutique situation,
    Map<TypeDeTache, _Groupe> groupes,
  ) {
    final parCode = <String, List<String>>{};
    for (final declinaison in situation.declinaisons) {
      final code = declinaison.codeBarres?.trim();
      if (code == null || code.isEmpty) {
        continue;
      }
      parCode.putIfAbsent(code, () => []).add(declinaison.declinaisonId);
    }
    for (final identifiants in parCode.values) {
      if (identifiants.length < 2) {
        continue;
      }
      identifiants.forEach(groupes[TypeDeTache.codesBarresEnDouble]!.ajouter);
    }
  }

  static void _classerLesLots({
    required SituationDeDeclinaison declinaison,
    required DateCalendaire aujourdhui,
    required Map<TypeDeTache, _Groupe> groupes,
    required bool peutVoirLesCouts,
    required void Function(Montant) surPerte,
    required void Function() surCoutManquant,
  }) {
    for (final situationDeLot in declinaison.lots) {
      if (!situationDeLot.stock.estPositive) {
        continue;
      }
      final statut = PolitiquePeremption.evaluer(
        datePeremption: situationDeLot.lot.datePeremption,
        aujourdhui: aujourdhui,
      );
      final type = _typeDeTache(statut.niveau);
      if (type == null) {
        continue;
      }

      Montant? valeur;
      final cout = situationDeLot.coutUnitaire;
      if (cout != null) {
        valeur = PolitiquePeremption.perteEstimee(
          stock: situationDeLot.stock,
          coutUnitaire: cout,
          diviseur: declinaison.diviseurDePrix,
        );
      }

      final groupe = groupes[type]!;
      groupe.ajouter(declinaison.declinaisonId);
      final peremption = situationDeLot.lot.datePeremption;
      if (peremption != null) {
        groupe.lots.add(
          AlerteDeLot(
            declinaisonId: declinaison.declinaisonId,
            lotId: situationDeLot.lot.id,
            produit: declinaison.libelle,
            numeroDeLot: situationDeLot.lot.numeroDeLot,
            reste: situationDeLot.stock,
            unite: declinaison.unite,
            datePeremption: peremption,
          ),
        );
      }
      if (valeur != null) {
        groupe.perte = (groupe.perte ?? Montant.zero) + valeur;
      }
      if (!NIVEAUX_EXPOSES.contains(statut.niveau)) {
        continue;
      }
      if (valeur == null) {
        surCoutManquant();
        continue;
      }
      surPerte(valeur);
    }
  }

  static void _classerLeStock(
    SituationDeDeclinaison declinaison,
    Map<TypeDeTache, _Groupe> groupes,
  ) {
    final aUnLotNegatif = declinaison.lots.any((lot) => lot.stock.estNegative);
    if (aUnLotNegatif || declinaison.stockTotal.estNegative) {
      groupes[TypeDeTache.anomaliesDeStock]!.ajouter(declinaison.declinaisonId);
      return;
    }
    if (declinaison.stockTotal.estZero && declinaison.lots.isNotEmpty) {
      groupes[TypeDeTache.ruptures]!.ajouter(declinaison.declinaisonId);
      return;
    }
    final seuil = declinaison.seuilDAlerte;
    if (seuil != null && declinaison.stockTotal.estPositive && declinaison.stockTotal <= seuil) {
      groupes[TypeDeTache.stockBas]!.ajouter(declinaison.declinaisonId);
    }
  }

  static TypeDeTache? _typeDeTache(NiveauPeremption niveau) {
    switch (niveau) {
      case NiveauPeremption.expire:
        return TypeDeTache.lotsExpires;
      case NiveauPeremption.jours3:
      case NiveauPeremption.jours7:
        return TypeDeTache.peremptionUrgente;
      case NiveauPeremption.jours15:
      case NiveauPeremption.jours30:
        return TypeDeTache.peremptionProche;
      case NiveauPeremption.jours60:
      case NiveauPeremption.jours90:
        return TypeDeTache.peremptionLointaine;
      case NiveauPeremption.aucun:
        return null;
    }
  }
}

class _Groupe {
  final List<String> declinaisonIds = [];
  final List<AlerteDeLot> lots = [];
  Montant? perte;

  void ajouter(String declinaisonId) {
    if (!declinaisonIds.contains(declinaisonId)) {
      declinaisonIds.add(declinaisonId);
    }
  }
}
