enum FamilleDUnite { piece, masse, volume, longueur }

// facteur : combien d'unites de base (piece, gramme, millilitre, centimetre)
enum UniteDeSaisie {
  piece("pièce", FamilleDUnite.piece, 1),
  gramme("g", FamilleDUnite.masse, 1),
  kilo("kg", FamilleDUnite.masse, 1000),
  tonne("t", FamilleDUnite.masse, 1000000),
  millilitre("ml", FamilleDUnite.volume, 1),
  centilitre("cl", FamilleDUnite.volume, 10),
  litre("L", FamilleDUnite.volume, 1000),
  centimetre("cm", FamilleDUnite.longueur, 1),
  metre("m", FamilleDUnite.longueur, 100);

  const UniteDeSaisie(this.symbole, this.famille, this.facteur);

  final String symbole;
  final FamilleDUnite famille;
  final int facteur;

  static List<UniteDeSaisie> pour(FamilleDUnite famille) {
    return values.where((unite) => unite.famille == famille).toList();
  }

  // "1,5" kg donne 1500 ; null si la saisie n'est pas valable
  int? enBase(String texte) {
    final propre = texte.trim().replaceAll(",", ".");
    final forme = RegExp(r"^(\d{1,7})(\.(\d{1,6}))?$").firstMatch(propre);
    if (forme == null) {
      return null;
    }
    final entier = int.parse(forme.group(1)!);
    final decimales = forme.group(3) ?? "";
    var diviseur = 1;
    for (var i = 0; i < decimales.length; i++) {
      diviseur = diviseur * 10;
    }
    var partie = 0;
    if (decimales.isNotEmpty) {
      partie = int.parse(decimales) * facteur;
    }
    if (partie % diviseur != 0) {
      return null;
    }
    final resultat = entier * facteur + partie ~/ diviseur;
    if (resultat <= 0) {
      return null;
    }
    return resultat;
  }

  // prix pour 1 de cette unite, ramene a 1 « vers » ; null s'il ne tombe pas juste
  int? convertirPrix(int prix, UniteDeSaisie vers) {
    final numerateur = prix * vers.facteur;
    if (numerateur % facteur != 0) {
      return null;
    }
    return numerateur ~/ facteur;
  }
}
