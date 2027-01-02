// empeche le verrouillage automatique pendant une activite systeme autorisee :
// appareil photo, galerie, scanner, partage, impression, fichier, Google ou biometrie
abstract final class GardeVerrouillage {
  static int _exceptionsActives = 0;
  static DateTime? _graceJusqua;
  static DateTime Function() _horloge = DateTime.now;

  static void configurerHorloge(DateTime Function() horloge) {
    _horloge = horloge;
  }

  static void reinitialiser() {
    _exceptionsActives = 0;
    _graceJusqua = null;
    _horloge = DateTime.now;
  }

  // vrai si une fenetre systeme autorisee est ouverte (ou vient tout juste de se fermer)
  static bool get estExempte {
    if (_exceptionsActives > 0) {
      return true;
    }
    final grace = _graceJusqua;
    if (grace != null && _horloge().isBefore(grace)) {
      return true;
    }
    return false;
  }

  static bool get doitVerrouiller => !estExempte;

  static Future<T> executer<T>(
    Future<T> Function() action, {
    Duration graceApresRetour = const Duration(milliseconds: 1500),
  }) async {
    _exceptionsActives += 1;
    try {
      return await action();
    } finally {
      _exceptionsActives -= 1;
      if (_exceptionsActives < 0) {
        _exceptionsActives = 0;
      }
      _graceJusqua = _horloge().add(graceApresRetour);
    }
  }
}
