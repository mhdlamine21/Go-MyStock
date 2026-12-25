import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/formatage_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/quantite.dart";

void main() {
  group("SaisiesDeCatalogue.montant", () {
    test("accepte espaces, espaces insecables et suffixe F", () {
      expect(SaisiesDeCatalogue.montant("1500"), const Montant(1500));
      expect(SaisiesDeCatalogue.montant("1 500"), const Montant(1500));
      expect(SaisiesDeCatalogue.montant("12 500 F"), const Montant(12500));
      expect(SaisiesDeCatalogue.montant("0"), Montant.zero);
    });

    test("refuse le vide, les lettres, les decimaux et les negatifs", () {
      expect(SaisiesDeCatalogue.montant(""), isNull);
      expect(SaisiesDeCatalogue.montant("abc"), isNull);
      expect(SaisiesDeCatalogue.montant("12,5"), isNull);
      expect(SaisiesDeCatalogue.montant("-5"), isNull);
    });
  });

  group("SaisiesDeCatalogue.quantite", () {
    test("des pieces entieres", () {
      expect(SaisiesDeCatalogue.quantite("24", UniteDeBase.piece), const Quantite(24));
      expect(SaisiesDeCatalogue.quantite("2,5", UniteDeBase.piece), isNull);
    });

    test("des kilos convertis en grammes, virgule ou point", () {
      expect(SaisiesDeCatalogue.quantite("1,5", UniteDeBase.gramme), const Quantite(1500));
      expect(SaisiesDeCatalogue.quantite("0.25", UniteDeBase.gramme), const Quantite(250));
      expect(SaisiesDeCatalogue.quantite("3", UniteDeBase.gramme), const Quantite(3000));
      expect(SaisiesDeCatalogue.quantite("1,5555", UniteDeBase.gramme), isNull);
    });
  });

  group("SaisiesDeCatalogue.dateFrancaise", () {
    test("lit JJ/MM/AAAA avec ou sans zero initial", () {
      expect(SaisiesDeCatalogue.dateFrancaise("05/03/2027"), DateCalendaire(2027, 3, 5));
      expect(SaisiesDeCatalogue.dateFrancaise("5/3/2027"), DateCalendaire(2027, 3, 5));
    });

    test("refuse les dates impossibles ou mal formees", () {
      expect(SaisiesDeCatalogue.dateFrancaise("31/02/2027"), isNull);
      expect(SaisiesDeCatalogue.dateFrancaise("2027-03-05"), isNull);
      expect(SaisiesDeCatalogue.dateFrancaise(""), isNull);
    });
  });

  group("FormatageDeStock", () {
    test("pieces, grammes et kilos", () {
      expect(FormatageDeStock.quantite(const Quantite(12), UniteDeBase.piece), "12");
      expect(FormatageDeStock.quantite(const Quantite(250), UniteDeBase.gramme), "250 g");
      expect(FormatageDeStock.quantite(const Quantite(1500), UniteDeBase.gramme), "1,5 kg");
      expect(FormatageDeStock.quantite(const Quantite(2000), UniteDeBase.gramme), "2 kg");
      expect(FormatageDeStock.quantite(const Quantite(-300), UniteDeBase.gramme), "-300 g");
    });
  });
}
