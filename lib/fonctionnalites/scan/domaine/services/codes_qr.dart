const String PREFIXE_QR_LOT = "GMS-LOT:";
const String PREFIXE_QR_PRODUIT = "GMS-PRD-";

// cree un code QR court unique pour un produit sans code-barres
String creerCodeProduitQr(String identifiant) {
  final propre = identifiant.replaceAll(RegExp(r"[^a-zA-Z0-9]"), "").toUpperCase();
  var court = propre;
  if (court.length > 8) {
    court = court.substring(0, 8);
  }
  return "$PREFIXE_QR_PRODUIT$court";
}

String creerQrDeLot(String lotId) {
  return "$PREFIXE_QR_LOT${lotId.trim()}";
}

// rend l'identifiant du lot si le code scanne est un QR de lot, sinon null
String? extraireLotIdDepuisQr(String codeScanne) {
  final propre = codeScanne.trim();
  if (!propre.startsWith(PREFIXE_QR_LOT)) {
    return null;
  }
  final lotId = propre.substring(PREFIXE_QR_LOT.length).trim();
  if (lotId.isEmpty) {
    return null;
  }
  return lotId;
}
