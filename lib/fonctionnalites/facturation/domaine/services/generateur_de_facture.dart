import "package:go_mystock/fonctionnalites/facturation/domaine/entites/facture.dart";
import "package:go_mystock/noyau/types/resultat.dart";

// genere un contenu de facture propre pret pour l'export PDF ou le partage (WhatsApp, e-mail)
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

    tampon
      ..writeln("---")
      ..writeln("Articles :");

    for (final ligne in facture.lignes) {
      tampon.writeln(
        "- ${ligne.libelle} (x${ligne.quantite}) : ${ligne.totalLigne.formater()}",
      );
    }

    tampon.writeln("---");
    if (facture.remise.francs > 0) {
      tampon
        ..writeln("Sous-total : ${facture.sousTotal.formater()}")
        ..writeln("Remise : -${facture.remise.formater()}");
    }
    tampon.writeln("TOTAL : ${facture.total.formater()}");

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
        "<td>${ligne.quantite}</td>"
        "<td>${ligne.prixUnitaire.formater()}</td>"
        "<td>${ligne.totalLigne.formater()}</td></tr>",
      );
    }
    final html = StringBuffer()
      ..writeln("<!DOCTYPE html><html lang=\"fr\"><head><meta charset=\"UTF-8\">")
      ..writeln("<title>Facture ${_echapperHtml(facture.numero)}</title></head><body>")
      ..writeln("<h1>${_echapperHtml(facture.nomBoutique)}</h1>")
      ..writeln("<p><strong>Facture :</strong> ${_echapperHtml(facture.numero)}<br>")
      ..writeln("<strong>Date :</strong> $date<br>")
      ..writeln("<strong>Client :</strong> ${_echapperHtml(facture.nomClient)}</p>")
      ..writeln("<table><thead><tr><th>Article</th><th>Qté</th><th>PU</th><th>Total</th></tr></thead>")
      ..writeln("<tbody>${lignesHtml.toString()}</tbody></table>")
      ..writeln("<p><strong>TOTAL : ${facture.total.formater()}</strong></p>")
      ..writeln("</body></html>");
    return Succes<String>(html.toString());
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

  static String _formaterDate(DateTime date) {
    final jour = date.day.toString().padLeft(2, "0");
    final mois = date.month.toString().padLeft(2, "0");
    return "$jour/$mois/${date.year}";
  }

  static String _echapperHtml(String texte) {
    return texte
        .replaceAll("&", "&amp;")
        .replaceAll("<", "&lt;")
        .replaceAll(">", "&gt;")
        .replaceAll("\"", "&quot;");
  }
}
