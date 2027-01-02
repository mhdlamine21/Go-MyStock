# Lot 19 : cahier de crédit lié aux ventes Lebalma

## Ce que ça fait
Chaque dette liée à une vente dans le **Cahier de crédit** affiche maintenant ses articles, la date et l'heure de la vente, le nom du vendeur, et un bouton **Facture PDF** qui ouvre la facture à jour avec tous les paiements enregistrés.

Lorsqu'un paiement ultérieur est enregistré, il est réparti automatiquement dans l'ordre sur les articles non soldés, sans jamais modifier ni supprimer l'historique initial en base (`paiements_dette` reste immuable). La fiche client propose aussi :
- **Vendre en Lebalma** : ouvre directement l'écran de vente en mode Lebalma avec ce client présélectionné.
- **Rappeler** (sur WhatsApp) : prépare un message poli avec le reste à payer et l'échéance éventuelle, ainsi que le lien `wa.me/221...`, prêt à copier et coller dans WhatsApp (sans plugin natif supplémentaire ni tiret long).
- **Date d'échéance au calendrier** pour les dettes manuelles.

Les notifications quotidiennes du gérant incluent désormais le nombre de dettes en retard et d'échéances Lebalma proches (sous 2 jours), sans jamais les afficher au vendeur. La sauvegarde en ligne inclut déjà les `clients`, `dettes` (avec `venteId`) et `paiements_dette` (vérifié par test).

## Fichiers principaux
- `lib/fonctionnalites/credit/domaine/services/repartition_paiements_dette.dart` : répartition pure des paiements ultérieurs sur les lignes, message WhatsApp poli et lien `wa.me`.
- `lib/fonctionnalites/credit/donnees/lecteur_detail_dette.dart` : lecture de la vente liée, du vendeur et construction de la facture PDF à jour.
- `lib/fonctionnalites/credit/presentation/ecran_cahier_de_credit.dart` : affichage complet des ventes liées, bouton **Vendre en Lebalma**, bouton **Facture PDF**, bouton **Rappeler**, et échéance au calendrier.
- `lib/fonctionnalites/notifications/domaine/services/resume_de_notifications.dart` et `lib/fonctionnalites/notifications/donnees/service_de_notifications.dart` : alertes d'échéance de crédit réservées au gérant.
- `test/fonctionnalites/credit/lot19_cahier_lie_test.dart` : tests de répartition, message WhatsApp, notifications par rôle, facture PDF mise à jour et inclusion dans la sauvegarde.

## Règle principale
L'historique des paiements est conservé intact en base : l'état « Payée », « En partie » ou « À crédit » de chaque article et le reste à payer de la facture sont toujours recalculés à partir du montant initial reçu et de la somme des paiements ultérieurs.
