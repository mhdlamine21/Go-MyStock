import "package:go_mystock/noyau/securite/role.dart";

// actions qui redemandent le code d'un gerant, meme si la session est deja ouverte
enum ActionSensible {
  annulerVente(Permission.annulerVente),
  accorderRemiseLibre(Permission.accorderRemiseLibre),
  vendreLotExpire(Permission.vendreLotExpire),
  gererUtilisateurs(Permission.gererUtilisateurs),
  gererSynchronisation(Permission.gererSynchronisation),
  voirMarges(Permission.voirMarges);

  const ActionSensible(this.permissionRequise);

  final Permission permissionRequise;
}
