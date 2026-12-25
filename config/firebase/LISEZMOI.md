# Configuration Firebase

1. Copier `dev.exemple.json` en `dev.json` (idem pour staging et prod).
2. Remplir les valeurs depuis la console Firebase, application Android `com.gomystock.app`.
3. Lancer : `flutter run --dart-define-from-file=config/firebase/dev.json`.

Sans fichier valide, l'application démarre hors ligne et la synchronisation reste désactivée.
Les fichiers réels sont ignorés par git, seuls les `.exemple.json` sont versionnés.
