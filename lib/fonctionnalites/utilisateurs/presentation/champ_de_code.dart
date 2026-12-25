import "package:flutter/material.dart";
import "package:flutter/services.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/noyau/securite/role.dart";

// code a 4 a 6 chiffres : jamais affiche en clair
class ChampDeCode extends StatelessWidget {
  const ChampDeCode({
    super.key,
    required this.controleur,
    required this.libelle,
    this.messageDErreur,
  });

  final TextEditingController controleur;
  final String libelle;
  final String? messageDErreur;

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controleur,
      obscureText: true,
      keyboardType: TextInputType.number,
      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
      maxLength: 6,
      decoration: InputDecoration(
        labelText: libelle,
        counterText: "",
        errorText: messageDErreur,
      ),
    );
  }
}

abstract final class SaisiesDeCode {
  static bool estComplet(String texte) {
    return texte.trim().length >= 4;
  }

  static String? erreurDeLongueur(String texte, {required String libelle}) {
    if (estComplet(texte)) {
      return null;
    }
    return "$libelle : 4 à 6 chiffres";
  }
}

// le gerant ne se desactive pas : on ne propose les actions que sur les autres comptes
bool peutEtreGere(Utilisateur utilisateur, String utilisateurConnecteId) {
  return utilisateur.id != utilisateurConnecteId && utilisateur.role != Role.gerant;
}
