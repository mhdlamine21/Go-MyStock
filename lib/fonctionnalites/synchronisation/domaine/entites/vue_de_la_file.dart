import "package:meta/meta.dart";

import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";

// ce que voit le gerant : les operations a suivre et leurs compteurs
@immutable
final class VueDeLaFile {
  const VueDeLaFile({required this.operations});

  final List<OperationEnAttente> operations;

  int get nombreEnAttente => _compter(StatutOperation.enAttente);

  int get nombreBloquees => _compter(StatutOperation.bloquee);

  int get nombreAbandonnees => _compter(StatutOperation.abandonnee);

  bool get estVide => operations.isEmpty;

  int _compter(StatutOperation statut) {
    return operations.where((operation) => operation.statut == statut).length;
  }
}
