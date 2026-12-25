// lecture tolerante d'un fichier csv : separateur detecte, guillemets, retours a la ligne windows
// aucune dependance : un export d'excel francais separe par des points-virgules
abstract final class LecteurDeCsv {
  static const List<String> _SEPARATEURS = [";", ",", "\t"];

  static List<List<String>> lire(String texte) {
    var contenu = texte;
    if (contenu.startsWith("﻿")) {
      contenu = contenu.substring(1);
    }
    final separateur = _detecterLeSeparateur(contenu);
    final lignes = <List<String>>[];
    var ligne = <String>[];
    final cellule = StringBuffer();
    var estEntreGuillemets = false;

    void terminerLaCellule() {
      ligne.add(cellule.toString());
      cellule.clear();
    }

    void terminerLaLigne() {
      terminerLaCellule();
      final estVide = ligne.every((valeur) => valeur.trim().isEmpty);
      if (!estVide) {
        lignes.add(ligne);
      }
      ligne = <String>[];
    }

    for (var indice = 0; indice < contenu.length; indice++) {
      final caractere = contenu[indice];
      if (estEntreGuillemets) {
        if (caractere == '"') {
          final estDouble = indice + 1 < contenu.length && contenu[indice + 1] == '"';
          if (estDouble) {
            cellule.write('"');
            indice += 1;
          } else {
            estEntreGuillemets = false;
          }
        } else {
          cellule.write(caractere);
        }
        continue;
      }
      if (caractere == '"') {
        estEntreGuillemets = true;
      } else if (caractere == separateur) {
        terminerLaCellule();
      } else if (caractere == "\n") {
        terminerLaLigne();
      } else if (caractere != "\r") {
        cellule.write(caractere);
      }
    }
    if (cellule.isNotEmpty || ligne.isNotEmpty) {
      terminerLaLigne();
    }
    return lignes;
  }

  // le separateur le plus frequent sur la premiere ligne, hors guillemets
  static String _detecterLeSeparateur(String contenu) {
    final finDeLigne = contenu.indexOf("\n");
    var premiere = contenu;
    if (finDeLigne >= 0) {
      premiere = contenu.substring(0, finDeLigne);
    }
    var meilleur = ";";
    var meilleurNombre = 0;
    for (final separateur in _SEPARATEURS) {
      final nombre = separateur.allMatches(premiere).length;
      if (nombre > meilleurNombre) {
        meilleur = separateur;
        meilleurNombre = nombre;
      }
    }
    return meilleur;
  }
}
