# Décision 007 : dette connue à la fin du jalon synchro

Liste tenue à jour pour ne rien oublier avant les testeurs. Chaque ligne a un déclencheur.

| Sujet | État | À faire quand |
| --- | --- | --- |
| Migrations de la base locale | `schemaVersion` 1, onCreate seulement : réinstaller après chaque changement de schéma | Avant la première version donnée à un vrai commerçant |
| Tests Dart | Jamais exécutés dans le bac à sable | Premier `flutter test` chez Lamine, corriger ce qui casse |
| Circuit de synchro | Jamais essayé contre un vrai Firebase | Dès que les projets `gomystock-dev` existent |
| Tests d'émulateur | Écrits, jamais lancés | Avec Java 21 chez Lamine, puis dans la CI |
| Clôtures de caisse | Locales, non synchronisées | Si un commerçant utilise deux caisses |
| Remises approuvées | Approbateur non vérifiable côté serveur | Si l'identité par personne devient nécessaire |
| `fournisseurs.dart` | 465 lignes, tous les fournisseurs au même endroit | Le découper par fonctionnalité quand le projet compile |
| Variantes de produits | Déclinaison par défaut seulement | Version 1.1 |
