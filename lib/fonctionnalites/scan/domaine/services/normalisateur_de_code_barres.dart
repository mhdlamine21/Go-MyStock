// une caméra ou un lecteur ajoute parfois des espaces ou des retours à la ligne
// et un clavier peut coller un code avec des tirets : on garde lettres et chiffres
abstract final class NormalisateurDeCodeBarres {
  static const int LONGUEUR_MAXIMUM = 48;

  // rend null quand rien d'exploitable ne reste
  static String? nettoyer(String? brut) {
    if (brut == null) {
      return null;
    }
    final propre = brut.replaceAll(RegExp(r"[^A-Za-z0-9]"), "");
    if (propre.isEmpty || propre.length > LONGUEUR_MAXIMUM) {
      return null;
    }
    return propre;
  }
}
