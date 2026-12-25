import "package:go_mystock/noyau/constantes.dart";
import "package:go_mystock/noyau/types/date_calendaire.dart";

// source de temps unique, remplacable dans les tests
abstract class Horloge {
  // instant courant en utc
  DateTime maintenant();

  DateCalendaire aujourdhui() => DateCalendaire.depuis(maintenant());
}

class HorlogeSysteme extends Horloge {
  @override
  DateTime maintenant() => DateTime.now().toUtc();
}

class HorlogeFixe extends Horloge {
  HorlogeFixe(this._instant);

  DateTime _instant;

  @override
  DateTime maintenant() => _instant;

  void avancer(Duration duree) {
    _instant = _instant.add(duree);
  }
}

// horloge corrigee avec l'ecart mesure contre l'heure du serveur
class HorlogeCorrigee extends Horloge {
  HorlogeCorrigee({required this.source, this.decalage = Duration.zero});

  final Horloge source;
  final Duration decalage;

  static Duration calculerDecalage({
    required DateTime heureServeur,
    required DateTime heureLocale,
  }) {
    return heureServeur.difference(heureLocale);
  }

  // un ecart important signale un telephone mal regle ou une fraude sur les dates
  bool estSuspecte({Duration tolerance = TOLERANCE_HORLOGE}) {
    return decalage.abs() > tolerance;
  }

  HorlogeCorrigee avecDecalage(Duration nouveauDecalage) {
    return HorlogeCorrigee(source: source, decalage: nouveauDecalage);
  }

  @override
  DateTime maintenant() => source.maintenant().add(decalage);
}
