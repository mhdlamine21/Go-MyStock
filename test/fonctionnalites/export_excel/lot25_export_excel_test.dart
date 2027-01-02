import "dart:convert";

import "package:archive/archive.dart";
import "package:drift/drift.dart" show Value;
import "package:drift/native.dart";
import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/export_excel/domaine/entites/options_export_excel.dart";
import "package:go_mystock/fonctionnalites/export_excel/donnees/generateur_xlsx.dart";
import "package:go_mystock/fonctionnalites/export_excel/donnees/lecteur_donnees_export.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/mode_de_paiement.dart";
import "package:go_mystock/fonctionnalites/ventes/domaine/entites/vente.dart";
import "package:go_mystock/noyau/donnees/base_locale.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

void main() {
  test("neutralise les formules Excel dangereuses (=, +, -, @)", () {
    expect(protegerTexteExcel("=SUM(A1:A2)"), "'=SUM(A1:A2)");
    expect(protegerTexteExcel("+cmd"), "'+cmd");
    expect(protegerTexteExcel("-500"), "'-500");
    expect(protegerTexteExcel("@alert"), "'@alert");
    expect(protegerTexteExcel("Riz cassé"), "Riz cassé");
  });

  test("vendeur refuse dans le lecteur d'export Excel", () async {
    final base = BaseLocale(NativeDatabase.memory());
    addTearDown(base.close);
    final res = await LecteurDonneesExport(base).charger(
      boutiqueId: "b1",
      role: Role.vendeur,
      filtres: FiltresExportExcel(
        types: const {TypeDonneeExport.ventes},
        debut: DateCalendaire(2027, 1, 1),
        fin: DateCalendaire(2027, 1, 31),
      ),
    );
    expect(res.erreurOuNull, isA<ExportRefuse>());
  });

  test("genere un vrai fichier .xlsx multi-feuilles avec filtres, totaux et cellules protegees", () async {
    final base = BaseLocale(NativeDatabase.memory());
    addTearDown(base.close);
    final t1 = DateTime.utc(2027, 1, 5, 10, 0);
    final tHorsPeriode = DateTime.utc(2026, 12, 1, 10, 0);

    await base.into(base.boutiques).insert(
          BoutiquesCompanion.insert(id: "b1", nom: "Boutique Teranga", creeLe: t1),
        );
    await base.into(base.utilisateurs).insert(
          UtilisateursCompanion.insert(id: "u1", boutiqueId: "b1", nom: "Awa", role: Role.gerant, creeLe: t1),
        );
    await base.into(base.produits).insert(
          ProduitsCompanion.insert(
            id: "p1",
            boutiqueId: "b1",
            nom: "=HYPERLINK(bad)",
            categorie: const Value("Boissons"),
            uniteDeBase: UniteDeBase.piece,
            creePar: const Value("u1"),
            creeLe: t1,
            modifieLe: t1,
          ),
        );
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v1",
            boutiqueId: "b1",
            emplacementId: "e1",
            utilisateurId: "u1",
            creeLe: t1,
            sousTotal: 1500,
            remiseMontant: 0,
            total: 1500,
            montantRecu: const Value(1000),
            modeDePaiement: ModeDePaiement.especes,
            clientNom: const Value("Fatou"),
            statut: StatutDeVente.validee,
          ),
        );
    await base.into(base.ventes).insert(
          VentesCompanion.insert(
            id: "v-old",
            boutiqueId: "b1",
            emplacementId: "e1",
            utilisateurId: "u1",
            creeLe: tHorsPeriode,
            sousTotal: 9999,
            remiseMontant: 0,
            total: 9999,
            modeDePaiement: ModeDePaiement.especes,
            clientNom: const Value("Fatou"),
            statut: StatutDeVente.validee,
          ),
        );

    final res = await LecteurDonneesExport(base).charger(
      boutiqueId: "b1",
      role: Role.gerant,
      filtres: FiltresExportExcel(
        types: const {TypeDonneeExport.produits, TypeDonneeExport.ventes},
        debut: DateCalendaire(2027, 1, 1),
        fin: DateCalendaire(2027, 1, 31),
        utilisateurId: "u1",
        utilisateurNom: "Awa",
      ),
    );
    expect(res.estSucces, isTrue);
    final feuilles = res.valeurOuNull!;
    expect(feuilles.length, 2);

    final octets = genererFichierXlsx(feuilles);
    final zip = ZipDecoder().decodeBytes(octets);

    final workbook = utf8.decode(zip.findFile("xl/workbook.xml")!.content as List<int>);
    expect(workbook, contains('name="Produits"'));
    expect(workbook, contains('name="Ventes"'));
    expect(workbook, isNot(contains('name="Pertes"')));

    final sheetProduits = utf8.decode(zip.findFile("xl/worksheets/sheet1.xml")!.content as List<int>);
    // formule neutralisee en texte inlineStr
    expect(sheetProduits, contains("&apos;=HYPERLINK(bad)"));
    expect(sheetProduits, contains('t="inlineStr"'));
    expect(sheetProduits, contains("Personne : Awa"));

    final sheetVentes = utf8.decode(zip.findFile("xl/worksheets/sheet2.xml")!.content as List<int>);
    // vente hors periode exclue, total = 1500, recu = 1000
    expect(sheetVentes, contains("<v>1500</v>"));
    expect(sheetVentes, contains("<v>1000</v>"));
    expect(sheetVentes, isNot(contains("9999")));
    expect(sheetVentes, contains("TOTAL"));
  });
}
