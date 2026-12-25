enum SensDuMouvement { entree, sortie, indifferent }

enum TypeDeMouvement {
  reception(SensDuMouvement.entree, exigeUnMotif: false),
  vente(SensDuMouvement.sortie, exigeUnMotif: false),
  annulationDeVente(SensDuMouvement.entree, exigeUnMotif: true),
  perte(SensDuMouvement.sortie, exigeUnMotif: true),
  casse(SensDuMouvement.sortie, exigeUnMotif: true),
  don(SensDuMouvement.sortie, exigeUnMotif: true),
  ajustementInventaire(SensDuMouvement.indifferent, exigeUnMotif: true);

  const TypeDeMouvement(this.sens, {required this.exigeUnMotif});

  final SensDuMouvement sens;

  // le motif alimente le rapport des pertes par motif et le journal d'audit
  final bool exigeUnMotif;
}
