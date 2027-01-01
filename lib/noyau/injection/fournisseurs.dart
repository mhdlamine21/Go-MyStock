import "package:connectivity_plus/connectivity_plus.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/definir_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/reauthentifier_action_sensible.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/cas_d_usage/verifier_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/depots/depot_d_authentification.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/depots/service_d_authentification_cloud.dart";
import "package:go_mystock/fonctionnalites/authentification/domaine/services/hacheur_de_pin.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_d_utilisateurs_local.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/depot_de_credentiels_local.dart";
import "package:go_mystock/fonctionnalites/authentification/donnees/service_d_authentification_desactive.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/cas_d_usage/consulter_les_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/cas_d_usage/cloturer_la_caisse.dart";
import "package:go_mystock/fonctionnalites/cloture/domaine/depots/depot_de_clotures.dart";
import "package:go_mystock/fonctionnalites/cloture/donnees/depot_de_clotures_local.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/encaisser_avec_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/cas_d_usage/gerer_le_credit.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/depots/depot_de_credit.dart";
import "package:go_mystock/fonctionnalites/credit/donnees/depot_de_credit_local.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/archiver_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/creer_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/modifier_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/cas_d_usage/restaurer_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/depots/depot_de_produits.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_catalogue_local.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_produits_local.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/configurer_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/gerer_les_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/cas_d_usage/rejoindre_une_boutique.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_configuration.dart";
import "package:go_mystock/fonctionnalites/configuration/domaine/depots/depot_de_parametres.dart";
import "package:go_mystock/fonctionnalites/configuration/donnees/depot_de_configuration_local.dart";
import "package:go_mystock/fonctionnalites/configuration/donnees/depot_de_parametres_local.dart";
import "package:go_mystock/fonctionnalites/importation/domaine/cas_d_usage/importer_produits.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/cas_d_usage/enregistrer_inventaire.dart";
import "package:go_mystock/fonctionnalites/pertes/domaine/cas_d_usage/declarer_perte.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/cas_d_usage/consulter_historique_des_pertes.dart";
import "package:go_mystock/fonctionnalites/rapports/domaine/cas_d_usage/consulter_rapports.dart";
import "package:go_mystock/fonctionnalites/rapports/donnees/depot_de_rapports_local.dart";
import "package:go_mystock/fonctionnalites/reception/domaine/cas_d_usage/recevoir_marchandise.dart";
import "package:go_mystock/fonctionnalites/reception/donnees/depot_de_receptions_local.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/depots/depot_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/donnees/depot_de_stock_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/suivre_la_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/telecharger_le_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/cas_d_usage/telecharger_le_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_catalogue_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/depot_du_journal_recu.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/file_d_attente.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/passerelle_serveur.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/depots/source_de_journal.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/coordinateur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/services/moteur_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/depot_du_catalogue_recu_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/depot_du_journal_recu_local.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/etat_du_reseau_connectivite.dart";
import "package:go_mystock/fonctionnalites/synchronisation/donnees/file_d_attente_locale.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/domaine/cas_d_usage/consulter_tableau_de_bord.dart";
import "package:go_mystock/fonctionnalites/tableau_de_bord/donnees/depot_de_situation_local.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/changer_statut_d_utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/creer_utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/domaine/cas_d_usage/reinitialiser_pin.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/annuler_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/cas_d_usage/enregistrer_vente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/depots/depot_de_ventes.dart";
import "package:go_mystock/fonctionnalites/ventes/donnees/depot_de_ventes_local.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/donnees/ouverture_base.dart";
import "package:go_mystock/noyau/identifiants/generateur_d_identifiants.dart";
import "package:go_mystock/noyau/identifiants/generateur_uuid.dart";
import "package:go_mystock/noyau/securite/session_de_travail.dart";
import "package:go_mystock/noyau/temps/horloge.dart";

// point unique de cablage : les ecrans lisent ces fournisseurs, jamais la base directement
// les tests remplacent un fournisseur par un faux sans toucher aux ecrans
final fournisseurHorloge = Provider<Horloge>((ref) {
  return HorlogeSysteme();
});

final fournisseurBaseLocale = Provider<BaseLocale>((ref) {
  final base = BaseLocale(ouvrirBaseLocale());
  ref.onDispose(base.close);
  return base;
});

final fournisseurConsulterTableauDeBord = Provider<ConsulterTableauDeBord>((ref) {
  return ConsulterTableauDeBord(
    depotDeSituation: DepotDeSituationLocal(ref.watch(fournisseurBaseLocale)),
    horloge: ref.watch(fournisseurHorloge),
  );
});

class NotifieurDeSession extends Notifier<SessionDeTravail?> {
  @override
  SessionDeTravail? build() {
    return null;
  }

  void ouvrir(SessionDeTravail session) {
    state = session;
  }

  void fermer() {
    state = null;
  }
}

// null tant que personne n'est connecte : le module de connexion l'alimente
final fournisseurSession = NotifierProvider<NotifieurDeSession, SessionDeTravail?>(
  NotifieurDeSession.new,
);

final fournisseurGenerateurDIdentifiants = Provider<GenerateurDIdentifiants>((ref) {
  return GenerateurUuid();
});

final fournisseurDepotDeCatalogue = Provider<DepotDeCatalogue>((ref) {
  return DepotDeCatalogueLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurEnregistrerVente = Provider<EnregistrerVente>((ref) {
  final base = ref.watch(fournisseurBaseLocale);
  final horloge = ref.watch(fournisseurHorloge);
  return EnregistrerVente(
    depotDeStock: DepotDeStockLocal(base, horloge),
    depotDeVentes: DepotDeVentesLocal(base, horloge),
    horloge: horloge,
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurHacheurDePin = Provider<HacheurDePin>((ref) {
  return HacheurDePin();
});

final fournisseurDepotDUtilisateurs = Provider<DepotDUtilisateurs>((ref) {
  return DepotDUtilisateursLocal(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurHorloge),
    ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurDepotDeParametres = Provider<DepotDeParametres>((ref) {
  return DepotDeParametresLocal(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurGererLesParametres = Provider<GererLesParametres>((ref) {
  return GererLesParametres(
    depotDeParametres: ref.watch(fournisseurDepotDeParametres),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurDepotDeConfiguration = Provider<DepotDeConfiguration>((ref) {
  return DepotDeConfigurationLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurVerifierPin = Provider<VerifierPin>((ref) {
  final base = ref.watch(fournisseurBaseLocale);
  final horloge = ref.watch(fournisseurHorloge);
  return VerifierPin(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    depotDeCredentiels: DepotDeCredentielsLocal(base, horloge),
    hacheur: ref.watch(fournisseurHacheurDePin),
    horloge: horloge,
  );
});

final fournisseurConfigurerBoutique = Provider<ConfigurerBoutique>((ref) {
  return ConfigurerBoutique(
    depotDeConfiguration: ref.watch(fournisseurDepotDeConfiguration),
    hacheur: ref.watch(fournisseurHacheurDePin),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurRejoindreUneBoutique = Provider<RejoindreUneBoutique>((ref) {
  return RejoindreUneBoutique(
    depotDeConfiguration: ref.watch(fournisseurDepotDeConfiguration),
    hacheur: ref.watch(fournisseurHacheurDePin),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurDepotDeProduits = Provider<DepotDeProduits>((ref) {
  return DepotDeProduitsLocal(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurHorloge),
    ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurCreerProduit = Provider<CreerProduit>((ref) {
  return CreerProduit(
    depotDeProduits: ref.watch(fournisseurDepotDeProduits),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

// remplace par SourceDeCatalogueFirestore au lancement quand firebase est pret
final fournisseurSourceDeCatalogue = Provider<SourceDeCatalogue>((ref) {
  throw UnimplementedError("brancher SourceDeCatalogueFirestore apres l'initialisation de firebase");
});

final fournisseurDepotDuCatalogueRecu = Provider<DepotDuCatalogueRecu>((ref) {
  return DepotDuCatalogueRecuLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurTelechargerLeCatalogue = Provider<TelechargerLeCatalogue>((ref) {
  return TelechargerLeCatalogue(
    source: ref.watch(fournisseurSourceDeCatalogue),
    depot: ref.watch(fournisseurDepotDuCatalogueRecu),
  );
});

// remplace par SourceDeJournalFirestore au lancement quand firebase est pret
final fournisseurSourceDeJournal = Provider<SourceDeJournal>((ref) {
  throw UnimplementedError("brancher SourceDeJournalFirestore apres l'initialisation de firebase");
});

final fournisseurDepotDuJournalRecu = Provider<DepotDuJournalRecu>((ref) {
  return DepotDuJournalRecuLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurTelechargerLeJournal = Provider<TelechargerLeJournal>((ref) {
  return TelechargerLeJournal(
    source: ref.watch(fournisseurSourceDeJournal),
    depot: ref.watch(fournisseurDepotDuJournalRecu),
  );
});

final fournisseurImporterProduits = Provider<ImporterProduits>((ref) {
  return ImporterProduits(creerProduit: ref.watch(fournisseurCreerProduit));
});

final fournisseurRecevoirMarchandise = Provider<RecevoirMarchandise>((ref) {
  final horloge = ref.watch(fournisseurHorloge);
  return RecevoirMarchandise(
    depotDeReceptions: DepotDeReceptionsLocal(ref.watch(fournisseurBaseLocale), horloge),
    horloge: horloge,
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurEtatDuReseau = Provider<EtatDuReseau>((ref) {
  return EtatDuReseauConnectivite(Connectivity());
});

// vrai quand un compte firebase est actuellement connecte sur l'appareil
final fournisseurCompteServeurConnecte = Provider<bool>((ref) {
  return false;
});

// remplace par ServiceDAuthentificationFirebase au lancement quand firebase est pret
final fournisseurServiceAuthentificationCloud = Provider<ServiceDAuthentificationCloud>((ref) {
  return const ServiceDAuthentificationDesactive();
});

// vrai quand firebase est initialise et pret (permet d'afficher les options cloud)
final fournisseurFirebaseActif = Provider<bool>((ref) {
  return false;
});

// suit les connexions et deconnexions du compte firebase de l'appareil
final fournisseurConnexionServeur = StreamProvider<bool>((ref) {
  return const Stream<bool>.empty();
});

// vrai quand ce telephone a un compte firebase et qu'un utilisateur est connecte dessus
// tant que c'est faux, l'indicateur compte les operations en attente sans rien envoyer
final fournisseurSynchroActivee = Provider<bool>((ref) {
  if (ref.watch(fournisseurSession) == null) {
    return false;
  }
  final etatInitial = ref.watch(fournisseurCompteServeurConnecte);
  return ref.watch(fournisseurConnexionServeur).valueOrNull ?? etatInitial;
});

// emet vrai quand une interface reseau est active : le declencheur y voit le retour du reseau
final fournisseurFluxDuReseau = Provider<Stream<bool>>((ref) {
  return Connectivity().onConnectivityChanged.map(
    (resultats) => !resultats.every((resultat) => resultat == ConnectivityResult.none),
  );
});

// remplace par PasserelleFirestore au lancement quand firebase est pret
final fournisseurPasserelleServeur = Provider<PasserelleServeur>((ref) {
  throw UnimplementedError("brancher PasserelleFirestore apres l'initialisation de firebase");
});

final fournisseurMoteurDeSynchro = Provider<MoteurDeSynchro>((ref) {
  return MoteurDeSynchro(
    file: ref.watch(fournisseurFileDAttente),
    passerelle: ref.watch(fournisseurPasserelleServeur),
    reseau: ref.watch(fournisseurEtatDuReseau),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurCoordinateurDeSynchro = Provider<CoordinateurDeSynchro>((ref) {
  return CoordinateurDeSynchro(
    expediteur: ref.watch(fournisseurMoteurDeSynchro),
    receveur: ref.watch(fournisseurTelechargerLeCatalogue),
    receveurDeJournal: ref.watch(fournisseurTelechargerLeJournal),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurFileDAttente = Provider<FileDAttente>((ref) {
  return FileDAttenteLocale(ref.watch(fournisseurBaseLocale));
});

final fournisseurDepotDeClotures = Provider<DepotDeClotures>((ref) {
  return DepotDeCloturesLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurDepotDeCredit = Provider<DepotDeCredit>((ref) {
  return DepotDeCreditLocal(ref.watch(fournisseurBaseLocale));
});

final fournisseurGererLeCredit = Provider<GererLeCredit>((ref) {
  return GererLeCredit(
    depot: ref.watch(fournisseurDepotDeCredit),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurEncaisserAvecCredit = Provider<EncaisserAvecCredit>((ref) {
  return EncaisserAvecCredit(
    depot: ref.watch(fournisseurDepotDeCredit),
    gererLeCredit: ref.watch(fournisseurGererLeCredit),
  );
});

final fournisseurCloturerLaCaisse = Provider<CloturerLaCaisse>((ref) {
  return CloturerLaCaisse(
    depotDeVentes: ref.watch(fournisseurDepotDeVentes),
    depotDeClotures: ref.watch(fournisseurDepotDeClotures),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurConsulterLesClotures = Provider<ConsulterLesClotures>((ref) {
  return ConsulterLesClotures(
    depotDeClotures: ref.watch(fournisseurDepotDeClotures),
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurSuivreLaSynchro = Provider<SuivreLaSynchro>((ref) {
  return SuivreLaSynchro(fileDAttente: ref.watch(fournisseurFileDAttente));
});

final fournisseurDepotDeStock = Provider<DepotDeStock>((ref) {
  return DepotDeStockLocal(ref.watch(fournisseurBaseLocale), ref.watch(fournisseurHorloge));
});

final fournisseurDeclarerPerte = Provider<DeclarerPerte>((ref) {
  return DeclarerPerte(
    depotDeStock: ref.watch(fournisseurDepotDeStock),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurEnregistrerInventaire = Provider<EnregistrerInventaire>((ref) {
  return EnregistrerInventaire(
    depotDeStock: ref.watch(fournisseurDepotDeStock),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurDepotDeVentes = Provider<DepotDeVentes>((ref) {
  return DepotDeVentesLocal(ref.watch(fournisseurBaseLocale), ref.watch(fournisseurHorloge));
});

final fournisseurAnnulerVente = Provider<AnnulerVente>((ref) {
  return AnnulerVente(
    depotDeVentes: ref.watch(fournisseurDepotDeVentes),
    horloge: ref.watch(fournisseurHorloge),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
  );
});

final fournisseurReauthentifierActionSensible = Provider<ReauthentifierActionSensible>((ref) {
  return ReauthentifierActionSensible(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    verifierPin: ref.watch(fournisseurVerifierPin),
  );
});

final fournisseurConsulterHistoriqueDesPertes = Provider<ConsulterHistoriqueDesPertes>((ref) {
  return ConsulterHistoriqueDesPertes(
    depotDeRapports: DepotDeRapportsLocal(ref.watch(fournisseurBaseLocale)),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurConsulterRapports = Provider<ConsulterRapports>((ref) {
  return ConsulterRapports(
    depotDeVentes: ref.watch(fournisseurDepotDeVentes),
    depotDeRapports: DepotDeRapportsLocal(ref.watch(fournisseurBaseLocale)),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurDepotDeCredentiels = Provider<DepotDeCredentiels>((ref) {
  return DepotDeCredentielsLocal(
    ref.watch(fournisseurBaseLocale),
    ref.watch(fournisseurHorloge),
  );
});

final fournisseurDefinirPin = Provider<DefinirPin>((ref) {
  return DefinirPin(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    depotDeCredentiels: ref.watch(fournisseurDepotDeCredentiels),
    hacheur: ref.watch(fournisseurHacheurDePin),
    verifierPin: ref.watch(fournisseurVerifierPin),
  );
});

final fournisseurCreerUtilisateur = Provider<CreerUtilisateur>((ref) {
  return CreerUtilisateur(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    hacheur: ref.watch(fournisseurHacheurDePin),
    generateur: ref.watch(fournisseurGenerateurDIdentifiants),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurChangerStatutDUtilisateur = Provider<ChangerStatutDUtilisateur>((ref) {
  return ChangerStatutDUtilisateur(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
  );
});

final fournisseurReinitialiserPin = Provider<ReinitialiserPin>((ref) {
  return ReinitialiserPin(
    depotDUtilisateurs: ref.watch(fournisseurDepotDUtilisateurs),
    depotDeCredentiels: ref.watch(fournisseurDepotDeCredentiels),
    hacheur: ref.watch(fournisseurHacheurDePin),
  );
});

final fournisseurModifierProduit = Provider<ModifierProduit>((ref) {
  return ModifierProduit(
    depotDeProduits: ref.watch(fournisseurDepotDeProduits),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurRestaurerProduit = Provider<RestaurerProduit>((ref) {
  return RestaurerProduit(
    depotDeProduits: ref.watch(fournisseurDepotDeProduits),
    horloge: ref.watch(fournisseurHorloge),
  );
});

final fournisseurArchiverProduit = Provider<ArchiverProduit>((ref) {
  return ArchiverProduit(
    depotDeProduits: ref.watch(fournisseurDepotDeProduits),
    depotDeStock: ref.watch(fournisseurDepotDeStock),
    horloge: ref.watch(fournisseurHorloge),
  );
});
