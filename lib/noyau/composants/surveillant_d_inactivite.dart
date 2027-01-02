import "dart:async";

import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/navigation/verrouilleur_de_session.dart";
import "package:go_mystock/noyau/injection/delai_d_inactivite.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/securite/politique_d_inactivite.dart";

// observe chaque toucher de l'application : sans activite, la session se verrouille
// au retour d'arriere-plan le delai est aussi verifie, un minuteur ne tourne pas en veille
class SurveillantDInactivite extends ConsumerStatefulWidget {
  const SurveillantDInactivite({
    super.key,
    required this.child,
    this.politique,
    this.intervalleDeVerification = const Duration(seconds: 10),
  });

  final Widget child;

  // null : le delai de la boutique est lu a chaque verification
  final PolitiqueDInactivite? politique;
  final Duration intervalleDeVerification;

  @override
  ConsumerState<SurveillantDInactivite> createState() => _EtatSurveillantDInactivite();
}

class _EtatSurveillantDInactivite extends ConsumerState<SurveillantDInactivite>
    with WidgetsBindingObserver {
  Timer? _minuteur;
  late DateTime _derniereActivite;

  @override
  void initState() {
    super.initState();
    _derniereActivite = ref.read(fournisseurHorloge).maintenant();
    WidgetsBinding.instance.addObserver(this);
    _minuteur = Timer.periodic(widget.intervalleDeVerification, (_) => _verifier());
  }

  @override
  void dispose() {
    _minuteur?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState etat) {
    if (etat == AppLifecycleState.paused) {
      // verrouille des que l'app quitte l'ecran, sauf fenetre systeme autorisee
      // (camera, galerie, scanner, partage, impression, Google, empreinte)
      if (ref.read(fournisseurSession) != null && GardeVerrouillage.doitVerrouiller) {
        VerrouilleurDeSession.verrouillerEnArrierePlan(ref);
      }
      return;
    }
    if (etat == AppLifecycleState.resumed) {
      _verifier();
    }
  }

  void _noterUneActivite() {
    _derniereActivite = ref.read(fournisseurHorloge).maintenant();
  }

  void _verifier() {
    if (ref.read(fournisseurSession) == null) {
      return;
    }
    final politique =
        widget.politique ?? PolitiqueDInactivite(delai: ref.read(fournisseurDelaiDInactivite));
    final expiree = politique.estExpiree(
      derniereActivite: _derniereActivite,
      maintenant: ref.read(fournisseurHorloge).maintenant(),
    );
    if (expiree) {
      VerrouilleurDeSession.verrouiller(ref);
    }
  }

  @override
  Widget build(BuildContext context) {
    // une nouvelle connexion repart d'un delai complet
    ref.listen(fournisseurSession, (_, nouvelle) {
      if (nouvelle != null) {
        _noterUneActivite();
      }
    });
    return Listener(
      behavior: HitTestBehavior.translucent,
      onPointerDown: (_) => _noterUneActivite(),
      onPointerMove: (_) => _noterUneActivite(),
      onPointerSignal: (_) => _noterUneActivite(),
      child: widget.child,
    );
  }
}
