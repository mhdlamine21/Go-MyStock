import "package:flutter_test/flutter_test.dart";

import "package:go_mystock/noyau/types/erreur_metier.dart";
import "package:go_mystock/noyau/types/resultat.dart";

void main() {
  group("Resultat", () {
    test("un succes expose sa valeur", () {
      const Resultat<int> resultat = Succes<int>(42);
      expect(resultat.estSucces, isTrue);
      expect(resultat.estEchec, isFalse);
      expect(resultat.valeurOuNull, 42);
      expect(resultat.erreurOuNull, isNull);
    });

    test("un echec expose son erreur", () {
      const Resultat<int> resultat = Echec<int>(QuantiteInvalide("trop petite"));
      expect(resultat.estEchec, isTrue);
      expect(resultat.valeurOuNull, isNull);
      expect(resultat.erreurOuNull?.code, "quantite_invalide");
    });

    test("plier appelle la bonne branche", () {
      const Resultat<int> succes = Succes<int>(2);
      const Resultat<int> echec = Echec<int>(QuantiteInvalide("non"));
      final texteSucces = succes.plier(
        siSucces: (valeur) => "ok $valeur",
        siEchec: (erreur) => "ko ${erreur.code}",
      );
      final texteEchec = echec.plier(
        siSucces: (valeur) => "ok $valeur",
        siEchec: (erreur) => "ko ${erreur.code}",
      );
      expect(texteSucces, "ok 2");
      expect(texteEchec, "ko quantite_invalide");
    });
  });
}
