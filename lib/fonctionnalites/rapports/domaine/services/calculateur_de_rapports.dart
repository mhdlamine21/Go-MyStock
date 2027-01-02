import "package:go_mystock/fonctionnalites/rapports/domaine/entites/rapport.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/entites/sortie_perdue.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente_consultee.dart";
import "package:go_mystock/noyau/types/montant.dart";

abstract final class CalculateurDeRapports {
  static RapportDeVentes ventes({
    required List<VenteConsultee> ventes,
    required DateTime debut,
    required DateTime fin,
  }) {
    var total = Montant.zero;
    var totalAnnule = Montant.zero;
    var nombreDeVentes = 0;
    var nombreAnnulees = 0;
    final nombreParMode = <ModeDePaiement, int>{};
    final totalParMode = <ModeDePaiement, Montant>{};

    for (final vente in ventes) {
      final instant = vente.creeLe.toUtc();
      if (instant.isBefore(debut) || !instant.isBefore(fin)) {
        continue;
      }
      if (vente.estAnnulee) {
        nombreAnnulees += 1;
        totalAnnule = totalAnnule + vente.argentRecu;
        continue;
      }
      nombreDeVentes += 1;
      total = total + vente.argentRecu;
      nombreParMode[vente.modeDePaiement] = (nombreParMode[vente.modeDePaiement] ?? 0) + 1;
      totalParMode[vente.modeDePaiement] =
          (totalParMode[vente.modeDePaiement] ?? Montant.zero) + vente.argentRecu;
    }

    final parMode = <VentesParMode>[];
    for (final mode in ModeDePaiement.values) {
      final nombre = nombreParMode[mode];
      if (nombre == null) {
        continue;
      }
      parMode.add(VentesParMode(mode: mode, nombre: nombre, total: totalParMode[mode]!));
    }
    parMode.sort((premier, second) => second.total.francs.compareTo(premier.total.francs));

    var panierMoyen = Montant.zero;
    if (nombreDeVentes > 0) {
      panierMoyen = Montant(total.francs ~/ nombreDeVentes);
    }
    return RapportDeVentes(
      nombreDeVentes: nombreDeVentes,
      total: total,
      panierMoyen: panierMoyen,
      nombreAnnulees: nombreAnnulees,
      totalAnnule: totalAnnule,
      parMode: parMode,
    );
  }

  // les motifs sont regroupes sans tenir compte des majuscules : « Vol » et « vol » sont un
  static RapportDePertes pertes({
    required List<SortiePerdue> sorties,
    required bool peutVoirLesCouts,
  }) {
    final groupes = <String, _GroupeDeMotif>{};
    final operations = <String>{};
    var coutsIncomplets = false;

    for (final sortie in sorties) {
      operations.add(sortie.operationId);
      final motif = sortie.motif.trim();
      final cle = motif.toLowerCase();
      final groupe = groupes.putIfAbsent(cle, () => _GroupeDeMotif(motif));
      groupe.operations.add(sortie.operationId);

      final cout = sortie.coutUnitaire;
      if (cout == null) {
        coutsIncomplets = true;
        continue;
      }
      groupe.valeur =
          groupe.valeur + cout.fois(sortie.quantite.unites, diviseur: sortie.diviseurDePrix);
    }

    final lignes = <PerteParMotif>[];
    var valeurTotale = Montant.zero;
    for (final groupe in groupes.values) {
      Montant? valeur;
      if (peutVoirLesCouts) {
        valeur = groupe.valeur;
        valeurTotale = valeurTotale + groupe.valeur;
      }
      lignes.add(
        PerteParMotif(
          motif: groupe.motif,
          nombreDeSorties: groupe.operations.length,
          valeurDAchat: valeur,
        ),
      );
    }
    lignes.sort(_comparer);

    Montant? total;
    if (peutVoirLesCouts) {
      total = valeurTotale;
    }
    return RapportDePertes(
      lignes: lignes,
      nombreDeSorties: operations.length,
      valeurTotale: total,
      coutsIncomplets: coutsIncomplets && peutVoirLesCouts,
    );
  }

  static int _comparer(PerteParMotif premier, PerteParMotif second) {
    final valeurPremier = premier.valeurDAchat?.francs ?? 0;
    final valeurSecond = second.valeurDAchat?.francs ?? 0;
    final parValeur = valeurSecond.compareTo(valeurPremier);
    if (parValeur != 0) {
      return parValeur;
    }
    final parNombre = second.nombreDeSorties.compareTo(premier.nombreDeSorties);
    if (parNombre != 0) {
      return parNombre;
    }
    return premier.motif.compareTo(second.motif);
  }
}

class _GroupeDeMotif {
  _GroupeDeMotif(this.motif);

  final String motif;
  final Set<String> operations = {};
  Montant valeur = Montant.zero;
}
