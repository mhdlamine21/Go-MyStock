import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/presentation/ecran_de_connexion.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/ecran_de_stock.dart";
import "package:go_mystock/fonctionnalites/credit/presentation/ecran_cahier_de_credit.dart";
import "package:go_mystock/fonctionnalites/inventaire/presentation/ecran_gestion_inventaires.dart";
import "package:go_mystock/fonctionnalites/menu/presentation/ecran_menu.dart";
import "package:go_mystock/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart";
import "package:go_mystock/fonctionnalites/notifications/donnees/service_de_notifications.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/tache_de_synchro_arriere_plan.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/declencheur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/ecran_d_accueil.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/presentation/ecran_d_alertes.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/ecran_de_caisse.dart";
import "package:go_mystock/noyau/composants/ecran_de_chargement.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/surveillant_d_inactivite.dart";
import "package:go_mystock/noyau/configuration/configuration_firebase.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/injection/initialisation_firebase.dart";
import "package:go_mystock/noyau/injection/surcharges_firebase.dart";
import "package:go_mystock/noyau/navigation/cle_de_navigation.dart";
import "package:go_mystock/noyau/navigation/coque_de_navigation.dart";
import "package:go_mystock/noyau/navigation/destination_courante.dart";
import "package:go_mystock/noyau/navigation/destination_principale.dart";
import "package:go_mystock/noyau/navigation/verrouilleur_de_session.dart";
import "package:go_mystock/noyau/theme/theme_go_mystock.dart";

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const _DemarrageGoMyStock());
}

// affiche immediatement la page de chargement pendant l'initialisation (hors ligne ou firebase)
class _DemarrageGoMyStock extends StatefulWidget {
  const _DemarrageGoMyStock();

  @override
  State<_DemarrageGoMyStock> createState() => _EtatDemarrageGoMyStock();
}

class _EtatDemarrageGoMyStock extends State<_DemarrageGoMyStock> {
  static const Duration _dureeMinimale = Duration(milliseconds: 1200);

  EtatDeFirebase? _etatFirebase;

  @override
  void initState() {
    super.initState();
    _initialiser();
  }

  Future<void> _initialiser() async {
    final resultats = await Future.wait<Object?>([
      // firebase est facultatif : sans configuration valide, l'appli reste entierement hors ligne
      initialiserFirebase(ConfigurationFirebase.depuisLEnvironnement()),
      Future<void>.delayed(_dureeMinimale),
    ]);
    if (!mounted) {
      return;
    }
    final etat = resultats.first as EtatDeFirebase;
    if (etat.estPret) {
      await planifierSynchroArrierePlan();
    }
    setState(() {
      _etatFirebase = etat;
    });
  }

  @override
  Widget build(BuildContext context) {
    final etat = _etatFirebase;
    if (etat == null) {
      return MaterialApp(
        title: "Go MyStock",
        debugShowCheckedModeBanner: false,
        theme: ThemeGoMyStock.clair,
        darkTheme: ThemeGoMyStock.sombre,
        themeMode: ThemeMode.system,
        home: const EcranDeChargement(),
      );
    }
    return ProviderScope(
      overrides: surchargesFirebase(etat),
      child: const ApplicationGoMyStock(),
    );
  }
}

class ApplicationGoMyStock extends StatelessWidget {
  const ApplicationGoMyStock({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: "Go MyStock",
      debugShowCheckedModeBanner: false,
      navigatorKey: CLE_DE_NAVIGATION,
      builder: (context, enfant) => SurveillantDInactivite(
        child: DeclencheurDeSynchro(child: enfant ?? const SizedBox()),
      ),
      theme: ThemeGoMyStock.clair,
      darkTheme: ThemeGoMyStock.sombre,
      themeMode: ThemeMode.system,
      home: const _PageRacine(),
    );
  }
}

// les ecrans reels arrivent module par module, chaque onglet affiche pour l'instant un etat vide
class _PageRacine extends ConsumerStatefulWidget {
  const _PageRacine();

  @override
  ConsumerState<_PageRacine> createState() => _EtatPageRacine();
}

class _EtatPageRacine extends ConsumerState<_PageRacine> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() async {
      await ref.read(fournisseurServiceDeNotifications).initialiser(
        surClic: (cible) {
          ref.read(fournisseurNotificationEnAttente.notifier).state = cible;
        },
      );
      _consommerNotificationSiPret();
    });
  }

  // Quand l'utilisateur touche une notification alors que l'app est verrouillee,
  // on memorise la destination ici et on l'ouvre des que la session s'ouvre.
  void _consommerNotificationSiPret() {
    if (!mounted) {
      return;
    }
    final session = ref.read(fournisseurSession);
    final cible = ref.read(fournisseurNotificationEnAttente);
    if (session == null || cible == null) {
      return;
    }
    ref.read(fournisseurNotificationEnAttente.notifier).state = null;
    ref.read(fournisseurServiceDeNotifications).effacerNotification(cible);
    if (cible == CibleNotification.alertes) {
      ref.read(fournisseurDestination.notifier).choisir(DestinationPrincipale.alertes);
      return;
    }
    final navigateur = CLE_DE_NAVIGATION.currentState;
    if (navigateur == null) {
      return;
    }
    if (cible == CibleNotification.credit) {
      navigateur.push(
        MaterialPageRoute<void>(builder: (_) => const EcranCahierDeCredit()),
      );
      return;
    }
    if (cible == CibleNotification.inventaires) {
      navigateur.push(
        MaterialPageRoute<void>(builder: (_) => const EcranGestionInventaires()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(fournisseurSession, (precedente, nouvelle) {
      if (precedente == null && nouvelle != null) {
        VerrouilleurDeSession.preparerPourNouvelleSession(ref, nouvelle.utilisateurId);
        WidgetsBinding.instance.addPostFrameCallback((_) => _consommerNotificationSiPret());
      }
    });
    ref.listen(fournisseurNotificationEnAttente, (_, cible) {
      if (cible != null) {
        WidgetsBinding.instance.addPostFrameCallback((_) => _consommerNotificationSiPret());
      }
    });
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EcranDeConnexion();
    }
    final destination = ref.watch(fournisseurDestination);
    return CoqueDeNavigation(
      destinationActive: destination,
      surSelection: ref.read(fournisseurDestination.notifier).choisir,
      contenu: _contenuPour(destination),
    );
  }

  Widget _contenuPour(DestinationPrincipale destination) {
    if (destination == DestinationPrincipale.vente) {
      return const EcranDeCaisse();
    }
    if (destination == DestinationPrincipale.accueil) {
      return const EcranDAccueil();
    }
    if (destination == DestinationPrincipale.stock) {
      return const EcranDeStock();
    }
    if (destination == DestinationPrincipale.alertes) {
      return const EcranDAlertes();
    }
    if (destination == DestinationPrincipale.menu) {
      return const EcranMenu();
    }
    return EtatVide(
      icone: destination.icone,
      titre: destination.libelle,
      message: "Cet écran arrive dans un prochain module.",
    );
  }
}
