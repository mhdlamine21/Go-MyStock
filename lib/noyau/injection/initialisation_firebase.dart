import "package:firebase_core/firebase_core.dart";

import "package:go_mystock/noyau/configuration/configuration_firebase.dart";

class EtatDeFirebase {
  const EtatDeFirebase({required this.estPret, this.raison});

  final bool estPret;

  // pourquoi firebase est desactive : l'appli fonctionne alors entierement hors ligne
  final String? raison;
}

// une erreur ici ne doit jamais empecher de vendre : on reste hors ligne et on garde la raison
Future<EtatDeFirebase> initialiserFirebase(ConfigurationFirebase configuration) async {
  final raison = configuration.raisonDInvalidite;
  if (raison != null) {
    return EtatDeFirebase(estPret: false, raison: raison);
  }
  try {
    await Firebase.initializeApp(
      options: FirebaseOptions(
        apiKey: configuration.cleDApi,
        appId: configuration.identifiantDApplication,
        messagingSenderId: configuration.numeroDExpediteur,
        projectId: configuration.identifiantDeProjet,
        storageBucket: configuration.stockage,
      ),
    );
    return const EtatDeFirebase(estPret: true);
  } on Exception catch (erreur) {
    return EtatDeFirebase(estPret: false, raison: "initialisation impossible : $erreur");
  }
}
