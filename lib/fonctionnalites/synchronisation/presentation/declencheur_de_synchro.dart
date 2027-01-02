import "dart:async";

import "package:flutter/widgets.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/notifications/donnees/service_de_notifications.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/controleur_de_la_synchro_auto.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/demandes_de_synchro.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";

// lance une passe de synchronisation quand quelque chose le justifie :
// ouverture de session, retour au premier plan, retour du reseau, demande d'un ecran, minuteur
class DeclencheurDeSynchro extends ConsumerStatefulWidget {
  const DeclencheurDeSynchro({
    super.key,
    required this.child,
    this.intervalle = const Duration(minutes: 5),
  });

  final Widget child;
  final Duration intervalle;

  @override
  ConsumerState<DeclencheurDeSynchro> createState() => _EtatDeclencheurDeSynchro();
}

class _EtatDeclencheurDeSynchro extends ConsumerState<DeclencheurDeSynchro>
    with WidgetsBindingObserver {
  Timer? _minuteur;
  StreamSubscription<bool>? _abonnementReseau;
  bool _etaitEnLigne = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    Future.microtask(() async {
      _etaitEnLigne = await ref.read(fournisseurEtatDuReseau).estEnLigne();
      _declencher();
    });
    _minuteur = Timer.periodic(widget.intervalle, (_) => _declencher());
    _abonnementReseau = ref.read(fournisseurFluxDuReseau).listen((estEnLigne) {
      // seul le retour du reseau compte : une coupure n'a rien a envoyer
      if (estEnLigne && !_etaitEnLigne) {
        _declencher();
      }
      _etaitEnLigne = estEnLigne;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _minuteur?.cancel();
    _abonnementReseau?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.resumed) {
      _declencher();
    }
  }

  void _declencher() {
    unawaited(ref.read(fournisseurControleurDeLaSynchroAuto.notifier).declencher());
    final session = ref.read(fournisseurSession);
    if (session != null) {
      unawaited(
        ref.read(fournisseurServiceDeNotifications).verifierEtNotifier(
              boutiqueId: session.boutiqueId,
              utilisateurId: session.utilisateurId,
              role: session.role,
            ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(fournisseurSession, (precedente, nouvelle) {
      if (precedente == null && nouvelle != null) {
        _declencher();
      }
    });
    ref.listen(fournisseurDemandesDeSynchro, (_, _) => _declencher());
    return widget.child;
  }
}
