import "package:drift/drift.dart";
import "package:drift/native.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/mouvement_de_stock.dart";
import "package:go_mystock/fonctionnalites/stock/domaine/entites/type_de_mouvement.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/types/quantite.dart";

const String BOUTIQUE_TEST = "boutique-1";
const String EMPLACEMENT_TEST = "emplacement-1";
const String DECLINAISON_TEST = "declinaison-1";

BaseLocale creerBaseEnMemoire() {
  return BaseLocale(
    NativeDatabase.memory(setup: (base) => base.execute("PRAGMA foreign_keys = ON")),
  );
}

// boutique, produit simple et declinaison par defaut
Future<void> preparerCatalogue(BaseLocale base) async {
  final maintenant = DateTime.utc(2026, 9, 1);
  await base.into(base.boutiques).insert(
        BoutiquesCompanion.insert(id: BOUTIQUE_TEST, nom: "Boutique test", creeLe: maintenant),
      );
  await base.into(base.emplacements).insert(
        EmplacementsCompanion.insert(
          id: EMPLACEMENT_TEST,
          boutiqueId: BOUTIQUE_TEST,
          nom: "Boutique",
        ),
      );
  await base.into(base.produits).insert(
        ProduitsCompanion.insert(
          id: "produit-1",
          boutiqueId: BOUTIQUE_TEST,
          nom: "Lait en poudre 400 g",
          uniteDeBase: UniteDeBase.piece,
          creeLe: maintenant,
          modifieLe: maintenant,
        ),
      );
  await base.into(base.declinaisons).insert(
        DeclinaisonsCompanion.insert(
          id: DECLINAISON_TEST,
          produitId: "produit-1",
          libelle: "Standard",
          prixDeVente: 3500,
          creeLe: maintenant,
          modifieLe: maintenant,
          estParDefaut: const Value(true),
        ),
      );
}

Future<void> ajouterLot(
  BaseLocale base, {
  required String id,
  String? datePeremption,
  DateTime? dateDeReception,
}) async {
  await base.into(base.lots).insert(
        LotsCompanion.insert(
          id: id,
          declinaisonId: DECLINAISON_TEST,
          numeroDeLot: "L-$id",
          dateDeReception: dateDeReception ?? DateTime.utc(2026, 9, 1, 8),
          datePeremption: Value(datePeremption),
        ),
      );
}

MouvementDeStock creerMouvement({
  required String id,
  required String operationId,
  required TypeDeMouvement type,
  required int variation,
  String? lotId,
  String? motif,
  String boutiqueId = BOUTIQUE_TEST,
}) {
  final resultat = MouvementDeStock.creer(
    id: id,
    boutiqueId: boutiqueId,
    emplacementId: EMPLACEMENT_TEST,
    declinaisonId: DECLINAISON_TEST,
    lotId: lotId,
    type: type,
    variation: Quantite(variation),
    horodatage: DateTime.utc(2026, 10, 17, 9),
    utilisateurId: "utilisateur-1",
    operationId: operationId,
    motif: motif,
  );
  return resultat.valeurOuNull!;
}
