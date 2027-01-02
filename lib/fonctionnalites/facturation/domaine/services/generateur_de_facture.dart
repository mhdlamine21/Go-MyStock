import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// genere un contenu de facture sans aucun cout ni marge, pret pour partage ou impression
abstract final class GenerateurDeFacture {
  static Resultat<String> genererTextePartage(FactureBoutique facture) {
    final erreur = _valider(facture);
    if (erreur != null) {
      return Echec<String>(erreur);
    }
    final date = _formaterDate(facture.dateEmission);
    final tampon = StringBuffer()
      ..writeln(facture.nomBoutique.trim())
      ..writeln("Facture n° ${facture.numero.trim()}")
      ..writeln("Date : $date")
      ..writeln("Client : ${facture.nomClient.trim()}");

    final telephone = facture.telephoneBoutique?.trim();
    if (telephone != null && telephone.isNotEmpty) {
      tampon.writeln("Tél. boutique : $telephone");
    }
    final caissier = _ligneCaissier(facture);
    if (caissier != null) {
      tampon.writeln("Encaissé par : $caissier");
    }

    tampon
      ..writeln("---")
      ..writeln("Articles :");

    for (final ligne in facture.lignes) {
      final qte = _quantiteAffichee(ligne);
      tampon.writeln(
        "- ${ligne.libelle} ($qte) : ${ligne.totalLigne.formater()} [${ligne.etat}]",
      );
    }

    tampon.writeln("---");
    if (facture.remise.francs > 0) {
      tampon
        ..writeln("Sous-total : ${facture.sousTotal.formater()}")
        ..writeln("Remise : -${facture.remise.formater()}");
    }
    tampon
      ..writeln("TOTAL : ${facture.total.formater()}")
      ..writeln("Payé : ${facture.paye.formater()}");
    if (facture.resteAPayer.francs > 0) {
      tampon.writeln("Reste à payer : ${facture.resteAPayer.formater()}");
    }

    return Succes<String>(tampon.toString().trimRight());
  }

  static Resultat<String> genererHtmlImprimable(FactureBoutique facture) {
    final erreur = _valider(facture);
    if (erreur != null) {
      return Echec<String>(erreur);
    }
    final date = _formaterDate(facture.dateEmission);
    final lignesHtml = StringBuffer();
    for (final ligne in facture.lignes) {
      lignesHtml.writeln(
        "<tr><td>${_echapperHtml(ligne.libelle)}</td>"
        "<td>${_echapperHtml(_quantiteAffichee(ligne))}</td>"
        "<td>${ligne.prixUnitaire.formater()}</td>"
        "<td>${ligne.totalLigne.formater()}</td>"
        "<td>${_echapperHtml(ligne.etat)}</td></tr>",
      );
    }
    final html = StringBuffer()
      ..writeln("<!DOCTYPE html><html lang=\"fr\"><head><meta charset=\"UTF-8\">")
      ..writeln("<title>Facture ${_echapperHtml(facture.numero)}</title></head><body>")
      ..writeln("<h1>${_echapperHtml(facture.nomBoutique)}</h1>")
      ..writeln("<p><strong>Facture :</strong> ${_echapperHtml(facture.numero)}<br>")
      ..writeln("<strong>Date :</strong> $date<br>")
      ..writeln("<strong>Client :</strong> ${_echapperHtml(facture.nomClient)}</p>")
      ..writeln(
        "<table><thead><tr><th>Article</th><th>Qté</th><th>PU</th>"
        "<th>Total</th><th>État</th></tr></thead>",
      )
      ..writeln("<tbody>${lignesHtml.toString()}</tbody></table>")
      ..writeln("<p><strong>TOTAL : ${facture.total.formater()}</strong><br>")
      ..writeln("Payé : ${facture.paye.formater()}");
    if (facture.resteAPayer.francs > 0) {
      html.write("<br>Reste à payer : ${facture.resteAPayer.formater()}");
    }
    html.writeln("</p></body></html>");
    return Succes<String>(html.toString());
  }

  static String _quantiteAffichee(LigneDeFacture ligne) {
    if (ligne.unite.trim().isNotEmpty) {
      return ligne.unite.trim();
    }
    return "x${ligne.quantite}";
  }

  static FactureInvalide? _valider(FactureBoutique facture) {
    if (facture.nomBoutique.trim().isEmpty) {
      return const FactureInvalide("le nom de la boutique est obligatoire");
    }
    if (facture.numero.trim().isEmpty) {
      return const FactureInvalide("le numero de facture est obligatoire");
    }
    if (facture.nomClient.trim().isEmpty) {
      return const FactureInvalide("le nom du client est obligatoire");
    }
    if (facture.lignes.isEmpty) {
      return const FactureInvalide("la facture doit contenir au moins une ligne");
    }
    for (final ligne in facture.lignes) {
      if (ligne.quantite <= 0) {
        return const FactureInvalide("chaque ligne doit avoir une quantite positive");
      }
      if (ligne.diviseurDePrix <= 0) {
        return const FactureInvalide("le diviseur de prix doit etre positif");
      }
    }
    return null;
  }

  static String? _ligneCaissier(FactureBoutique facture) {
    final nom = facture.nomCaissier?.trim() ?? "";
    final role = facture.roleCaissier?.trim() ?? "";
    if (nom.isEmpty) {
      return null;
    }
    if (role.isNotEmpty) {
      return "$nom ($role)";
    }
    return nom;
  }

  static String _formaterDate(DateTime date) {
    final local = date.toLocal();
    final jour = local.day.toString().padLeft(2, "0");
    final mois = local.month.toString().padLeft(2, "0");
    final heure = local.hour.toString().padLeft(2, "0");
    final minute = local.minute.toString().padLeft(2, "0");
    return "$jour/$mois/${local.year} à $heure h $minute";
  }

  static String _echapperHtml(String texte) {
    return texte
        .replaceAll("&", "&amp;")
        .replaceAll("<", "&lt;")
        .replaceAll(">", "&gt;")
        .replaceAll("\"", "&quot;");
  }
}
