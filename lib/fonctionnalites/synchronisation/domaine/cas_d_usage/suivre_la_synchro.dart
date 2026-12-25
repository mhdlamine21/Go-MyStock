import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/file_d_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/erreurs_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/vue_de_la_file.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/erreurs_de_vente.dart";
import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// le gerant voit la file, relance une operation bloquee ou l'ecarte avec un motif
// une operation ecartee n'est jamais supprimee : elle garde sa charge et sa derniere erreur
class SuivreLaSynchro {
  SuivreLaSynchro({required FileDAttente fileDAttente}) : _fileDAttente = fileDAttente;

  final FileDAttente _fileDAttente;

  Future<Resultat<VueDeLaFile>> consulter({required Role role}) async {
    if (!_peutGerer(role)) {
      return const Echec<VueDeLaFile>(PermissionRefusee("ce role ne gere pas la synchro"));
    }
    final operations = await _fileDAttente.operationsASuivre(limite: LIMITE_OPERATIONS_AFFICHEES);
    return Succes<VueDeLaFile>(VueDeLaFile(operations: operations));
  }

  Future<Resultat<void>> relancer({required Role role, required String operationId}) async {
    final erreur = await _verifier(role, operationId);
    if (erreur != null) {
      return Echec<void>(erreur);
    }
    await _fileDAttente.reessayer(operationId);
    return const Succes<void>(null);
  }

  Future<Resultat<void>> ecarter({
    required Role role,
    required String operationId,
    required String motif,
  }) async {
    final motifNettoye = motif.trim();
    if (motifNettoye.isEmpty) {
      return const Echec<void>(MotifDEcartementRequis());
    }
    final erreur = await _verifier(role, operationId);
    if (erreur != null) {
      return Echec<void>(erreur);
    }
    await _fileDAttente.abandonner(operationId, motif: motifNettoye);
    return const Succes<void>(null);
  }

  bool _peutGerer(Role role) {
    return PolitiqueDePermissions.autorise(role, Permission.gererSynchronisation);
  }

  Future<ErreurMetier?> _verifier(Role role, String operationId) async {
    if (!_peutGerer(role)) {
      return const PermissionRefusee("ce role ne gere pas la synchro");
    }
    final operation = await _fileDAttente.trouver(operationId);
    if (operation == null) {
      return const OperationIntrouvable();
    }
    if (operation.statut != StatutOperation.bloquee) {
      return const OperationNonBloquee();
    }
    return null;
  }
}
