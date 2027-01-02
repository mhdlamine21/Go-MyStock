# Lot 28 : préparation du rendu final

## Ce que ça fait
- **Signature release sécurisée** ([build.gradle.kts](file:///c:/Users/mouha/Documents/Apprentissage/Developpement/Mobile/Dart/Flutter/Projet/go_mystock/android/app/build.gradle.kts)) : lit `android/key.properties` s'il est présent (et retombe sur la clé debug sinon pour ne pas casser la CI). Modèle ajouté dans `android/key.properties.exemple`. **Aucune clé ni mot de passe n'a été créé ni committé.**
- **Permissions documentées** une par une dans `README.md` (`INTERNET`, `CAMERA`, `USE_BIOMETRIC`, `POST_NOTIFICATIONS`).
- **Contrôle de sécurité** : `.gitignore` ignore `config/firebase/*.json`, `google-services.json`, `key.properties`, `*.jks`, `*.keystore` ; `allowBackup="false"` ; codes PIN locaux uniquement ; coûts invisibles au vendeur.
- **Documentation finale** : `README.md` complet (avec contributions issues de `git shortlog -sn --all`) et `docs/rapport_technique.md` prêt à exporter en PDF avec le schéma complet des 25 tables SQLite.
