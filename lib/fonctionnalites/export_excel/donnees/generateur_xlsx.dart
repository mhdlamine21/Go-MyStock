import "dart:convert";
import "dart:typed_data";

import "package:archive/archive.dart";

import "package:go_mystock/fonctionnalites/export_excel/domaine/entites/options_export_excel.dart";

// Un fichier .xlsx est simplement un zip contenant plusieurs fichiers XML (standard OOXML).
// On le construit avec `archive` (deja installe) pour eviter le conflit de version xml
// entre le paquet `excel` et `pdf ^3.14.0`.
Uint8List genererFichierXlsx(List<FeuilleExport> feuilles) {
  final archive = Archive();
  final noms = _normaliserNomsFeuilles(feuilles);

  _ajouterXml(archive, "[Content_Types].xml", _contentTypes(feuilles.length));
  _ajouterXml(archive, "_rels/.rels", _rootRels());
  _ajouterXml(archive, "xl/workbook.xml", _workbook(noms));
  _ajouterXml(archive, "xl/_rels/workbook.xml.rels", _workbookRels(feuilles.length));
  _ajouterXml(archive, "xl/styles.xml", _styles());

  for (var i = 0; i < feuilles.length; i++) {
    final xmlFeuille = _construireFeuilleXml(feuilles[i]);
    _ajouterXml(archive, "xl/worksheets/sheet${i + 1}.xml", xmlFeuille);
  }

  final code = ZipEncoder().encode(archive);
  return Uint8List.fromList(code);
}

void _ajouterXml(Archive archive, String chemin, String contenu) {
  final octets = utf8.encode(contenu);
  archive.addFile(ArchiveFile(chemin, octets.length, octets));
}

List<String> _normaliserNomsFeuilles(List<FeuilleExport> feuilles) {
  final dejaPris = <String>{};
  final resultat = <String>[];
  for (var i = 0; i < feuilles.length; i++) {
    var propre = feuilles[i].nom.replaceAll(RegExp(r"[\[\]:*?/\\]"), "_").trim();
    if (propre.isEmpty) {
      propre = "Feuille${i + 1}";
    }
    if (propre.length > 31) {
      propre = propre.substring(0, 31);
    }
    var unique = propre;
    var suffixe = 2;
    while (dejaPris.contains(unique)) {
      final fin = "_$suffixe";
      var taille = propre.length;
      if (taille + fin.length > 31) {
        taille = 31 - fin.length;
      }
      unique = "${propre.substring(0, taille)}$fin";
      suffixe += 1;
    }
    dejaPris.add(unique);
    resultat.add(unique);
  }
  return resultat;
}

String _echapperXml(String texte) {
  return texte
      .replaceAll("&", "&amp;")
      .replaceAll("<", "&lt;")
      .replaceAll(">", "&gt;")
      .replaceAll('"', "&quot;")
      .replaceAll("'", "&apos;");
}

String _colonneLettre(int index) {
  var n = index + 1;
  final tampon = StringBuffer();
  while (n > 0) {
    final reste = (n - 1) % 26;
    tampon.write(String.fromCharCode(65 + reste));
    n = (n - 1) ~/ 26;
  }
  return tampon.toString().split("").reversed.join();
}

// nombre de jours depuis le 30/12/1899 (epoch Excel 1900)
double _dateEnSerieExcel(DateTime date) {
  final utc = DateTime.utc(date.year, date.month, date.day);
  final base = DateTime.utc(1899, 12, 30);
  return utc.difference(base).inDays.toDouble();
}

String _celluleXml(String ref, CelluleExport cellule, {int styleTexte = 0, int styleNombre = 2}) {
  if (cellule is CelluleTexte) {
    final protege = _echapperXml(protegerTexteExcel(cellule.valeur));
    return '<c r="$ref" t="inlineStr" s="$styleTexte"><is><t xml:space="preserve">$protege</t></is></c>';
  }
  if (cellule is CelluleNombre) {
    return '<c r="$ref" s="$styleNombre"><v>${cellule.valeur}</v></c>';
  }
  final date = (cellule as CelluleDate).valeur;
  return '<c r="$ref" s="3"><v>${_dateEnSerieExcel(date)}</v></c>';
}

String _construireFeuilleXml(FeuilleExport feuille) {
  final tampon = StringBuffer();
  tampon.write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>');
  tampon.write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">');
  tampon.write("<sheetData>");

  // ligne 1 : titre
  tampon.write('<row r="1">');
  tampon.write(_celluleXml("A1", CelluleTexte(feuille.titre), styleTexte: 1));
  tampon.write("</row>");

  // ligne 2 : rappel des filtres
  tampon.write('<row r="2">');
  tampon.write(_celluleXml("A2", CelluleTexte(feuille.resumeFiltres), styleTexte: 0));
  tampon.write("</row>");

  // ligne 4 : en-tetes en gras
  tampon.write('<row r="4">');
  for (var c = 0; c < feuille.entetes.length; c++) {
    final ref = "${_colonneLettre(c)}4";
    tampon.write(_celluleXml(ref, CelluleTexte(feuille.entetes[c]), styleTexte: 1));
  }
  tampon.write("</row>");

  // lignes de donnees a partir de la ligne 5
  var numeroLigne = 5;
  for (final ligne in feuille.lignes) {
    tampon.write('<row r="$numeroLigne">');
    for (var c = 0; c < ligne.length; c++) {
      final ref = "${_colonneLettre(c)}$numeroLigne";
      tampon.write(_celluleXml(ref, ligne[c]));
    }
    tampon.write("</row>");
    numeroLigne += 1;
  }

  final total = feuille.ligneTotal;
  if (total != null) {
    tampon.write('<row r="$numeroLigne">');
    for (var c = 0; c < total.length; c++) {
      final ref = "${_colonneLettre(c)}$numeroLigne";
      tampon.write(_celluleXml(ref, total[c], styleTexte: 1, styleNombre: 4));
    }
    tampon.write("</row>");
  }

  tampon.write("</sheetData></worksheet>");
  return tampon.toString();
}

String _contentTypes(int nbFeuilles) {
  final overrides = StringBuffer();
  for (var i = 1; i <= nbFeuilles; i++) {
    overrides.write(
      '<Override PartName="/xl/worksheets/sheet$i.xml" '
      'ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">'
      '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>'
      '<Default Extension="xml" ContentType="application/xml"/>'
      '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>'
      '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>'
      "$overrides"
      "</Types>";
}

String _rootRels() {
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
      'Target="xl/workbook.xml"/>'
      "</Relationships>";
}

String _workbook(List<String> noms) {
  final sheets = StringBuffer();
  for (var i = 0; i < noms.length; i++) {
    final nom = _echapperXml(noms[i]);
    sheets.write('<sheet name="$nom" sheetId="${i + 1}" r:id="rId${i + 1}"/>');
  }
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
      'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
      "<sheets>$sheets</sheets>"
      "</workbook>";
}

String _workbookRels(int nbFeuilles) {
  final rels = StringBuffer();
  for (var i = 1; i <= nbFeuilles; i++) {
    rels.write(
      '<Relationship Id="rId$i" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
      'Target="worksheets/sheet$i.xml"/>',
    );
  }
  final styleId = nbFeuilles + 1;
  rels.write(
    '<Relationship Id="rId$styleId" '
    'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
    'Target="styles.xml"/>',
  );
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      "$rels"
      "</Relationships>";
}

// styles : 0 texte, 1 gras, 2 nombre entier, 3 date dd/mm/yyyy, 4 nombre gras
String _styles() {
  return '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<numFmts count="1"><numFmt numFmtId="164" formatCode="dd/mm/yyyy"/></numFmts>'
      '<fonts count="2">'
      '<font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font>'
      "</fonts>"
      '<fills count="2"><fill><patternFill patternType="none"/></fill><fill><patternFill patternType="gray125"/></fill></fills>'
      '<borders count="1"><border><left/><right/><top/><bottom/><diagonal/></border></borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="5">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1"/>'
      '<xf numFmtId="3" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="3" fontId="1" fillId="0" borderId="0" xfId="0" applyFont="1" applyNumberFormat="1"/>'
      "</cellXfs>"
      "</styleSheet>";
}
