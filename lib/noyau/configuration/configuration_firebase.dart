import "package:meta/meta.dart";

enum Environnement {
  dev("gomystock-dev"),
  staging("gomystock-staging"),
  prod("gomystock-prod");

  const Environnement(this.projetAttendu);

  // un projet ne sert qu'a son environnement : une appli de test n'ecrit jamais en production
  final String projetAttendu;
}

// valeurs lues au lancement avec --dart-define-from-file=config/firebase/<environnement>.json
// aucune cle n'est ecrite dans le code : sans configuration complete, l'appli reste hors ligne
@immutable
final class ConfigurationFirebase {
  const ConfigurationFirebase({
    required this.environnement,
    required this.cleDApi,
    required this.identifiantDApplication,
    required this.numeroDExpediteur,
    required this.identifiantDeProjet,
    required this.stockage,
  });

  // lecture des constantes de compilation, vides quand le fichier de configuration manque
  factory ConfigurationFirebase.depuisLEnvironnement() {
    const nom = String.fromEnvironment("ENVIRONNEMENT", defaultValue: "dev");
    var environnement = Environnement.dev;
    for (final candidat in Environnement.values) {
      if (candidat.name == nom) {
        environnement = candidat;
      }
    }
    return ConfigurationFirebase(
      environnement: environnement,
      cleDApi: const String.fromEnvironment("FIREBASE_CLE_API"),
      identifiantDApplication: const String.fromEnvironment("FIREBASE_ID_APPLICATION"),
      numeroDExpediteur: const String.fromEnvironment("FIREBASE_NUMERO_EXPEDITEUR"),
      identifiantDeProjet: const String.fromEnvironment("FIREBASE_ID_PROJET"),
      stockage: const String.fromEnvironment("FIREBASE_STOCKAGE"),
    );
  }

  final Environnement environnement;
  final String cleDApi;
  final String identifiantDApplication;
  final String numeroDExpediteur;
  final String identifiantDeProjet;
  final String stockage;

  // null quand tout est bon, sinon la raison pour laquelle firebase reste desactive
  String? get raisonDInvalidite {
    if (cleDApi.isEmpty ||
        identifiantDApplication.isEmpty ||
        numeroDExpediteur.isEmpty ||
        identifiantDeProjet.isEmpty) {
      return "configuration firebase absente ou incomplete";
    }
    if (identifiantDeProjet != environnement.projetAttendu) {
      return "le projet $identifiantDeProjet ne correspond pas a l'environnement "
          "${environnement.name}";
    }
    return null;
  }

  bool get estValide => raisonDInvalidite == null;
}
