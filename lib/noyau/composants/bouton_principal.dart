import "package:flutter/material.dart";

import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";

// bouton d'action principale : 52 dp de haut, desactive pendant le chargement pour eviter
// un double envoi, avec un texte qui annonce l'attente
class BoutonPrincipal extends StatelessWidget {
  const BoutonPrincipal({
    super.key,
    required this.libelle,
    required this.auClic,
    this.icone,
    this.estEnChargement = false,
  });

  final String libelle;

  // null : bouton desactive
  final VoidCallback? auClic;
  final NomIcone? icone;
  final bool estEnChargement;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    VoidCallback? action = auClic;
    if (estEnChargement) {
      action = null;
    }
    Widget contenu = Text(libelle, textAlign: TextAlign.center);
    final nomIcone = icone;
    if (estEnChargement) {
      contenu = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(strokeWidth: 2, color: jetons.surPrimaire),
          ),
          const SizedBox(width: 12),
          const Flexible(child: Text("Veuillez patienter")),
        ],
      );
    } else if (nomIcone != null) {
      contenu = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconeGoMyStock(nomIcone, couleur: jetons.surPrimaire),
          const SizedBox(width: 8),
          Flexible(child: Text(libelle, textAlign: TextAlign.center)),
        ],
      );
    }
    return FilledButton(onPressed: action, child: contenu);
  }
}
