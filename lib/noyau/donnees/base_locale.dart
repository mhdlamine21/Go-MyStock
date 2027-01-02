import "package:drift/drift.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/credit/domaine/entites/client_credit.dart";
import "package:go_mystock/fonctionnalites/inventaire/domaine/entites/inventaire_programme.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/fonctionnalites/synchronisation/domaine/entites/operation_en_attente.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/tables/tables_authentification.dart";
import "package:go_mystock/noyau/donnees/tables/tables_boutique.dart";
import "package:go_mystock/noyau/donnees/tables/tables_catalogue.dart";
import "package:go_mystock/noyau/donnees/tables/tables_cloture.dart";
import "package:go_mystock/noyau/donnees/tables/tables_conditionnements.dart";
import "package:go_mystock/noyau/donnees/tables/tables_credit.dart";
import "package:go_mystock/noyau/donnees/tables/tables_historique_prix.dart";
import "package:go_mystock/noyau/donnees/tables/tables_inventaires.dart";
import "package:go_mystock/noyau/donnees/tables/tables_longueur_pin.dart";
import "package:go_mystock/noyau/donnees/tables/tables_parametres.dart";
import "package:go_mystock/noyau/donnees/tables/tables_reglage_vente.dart";
import "package:go_mystock/noyau/donnees/tables/tables_stock.dart";
import "package:go_mystock/noyau/donnees/tables/tables_synchronisation.dart";
import "package:go_mystock/noyau/donnees/tables/tables_ventes.dart";
import "package:go_mystock/noyau/securite/role.dart";

part "base_locale.g.dart";

// source de verite locale : l'application lit et ecrit ici, jamais directement sur le reseau
@DriftDatabase(
  tables: [
    Boutiques,
    Emplacements,
    Produits,
    Declinaisons,
    Conditionnements,
    HistoriquePrix,
    Lots,
    CoutsLots,
    MouvementsDeStock,
    OperationsEnAttente,
    Ventes,
    LignesDeVente,
    Utilisateurs,
    CredentielsLocaux,
    LongueursDePin,
    Clotures,
    Clients,
    Dettes,
    PaiementsDette,
    ReglagesDeBoutique,
    ReglagesDeVente,
    PlanningsDInventaire,
    SessionsDInventaire,
    LignesDInventaire,
    CurseursDeSynchro,
  ],
)
class BaseLocale extends _$BaseLocale {
  BaseLocale(super.executeur);

  @override
  int get schemaVersion => 1;

  @override
  MigrationStrategy get migration {
    return MigrationStrategy(
      onCreate: (migrateur) async {
        await migrateur.createAll();
      },
      // TODO: ajouter les migrations par etapes des la premiere version publiee
      beforeOpen: (details) async {
        await customStatement("PRAGMA foreign_keys = ON");
      },
    );
  }
}
