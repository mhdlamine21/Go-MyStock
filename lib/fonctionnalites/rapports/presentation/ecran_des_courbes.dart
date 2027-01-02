import "package:fl_chart/fl_chart.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/rapports/domaine/entites/donnees_de_courbes.dart";
import "package:go_mystock/fonctionnalites/rapports/donnees/service_demo_et_courbes.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

class EcranDesCourbes extends ConsumerStatefulWidget {
  const EcranDesCourbes({super.key, this.boutiqueIdForce});

  // permet d'afficher la boutique de demonstration sans toucher la boutique reelle
  final String? boutiqueIdForce;

  @override
  ConsumerState<EcranDesCourbes> createState() => _EtatEcranDesCourbes();
}

class _EtatEcranDesCourbes extends ConsumerState<EcranDesCourbes> {
  DonneesDeCourbes? _donnees;
  bool _chargement = true;
  bool _demoActive = false;
  // 7 = sept jours, 30 = trente jours, 0 = tout
  int _joursFiltre = 30;

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    final session = ref.read(fournisseurSession);
    if (session == null) {
      return;
    }
    final base = ref.read(fournisseurBaseLocale);
    final demoExiste = await ServiceDeDemonstration(base).existe();
    var cibleId = widget.boutiqueIdForce ?? session.boutiqueId;
    if (_demoActive && demoExiste) {
      cibleId = BOUTIQUE_DEMO_ID;
    }
    DateTime? depuis;
    if (_joursFiltre > 0) {
      depuis = ref.read(fournisseurHorloge).maintenant().subtract(Duration(days: _joursFiltre));
    }
    final donnees = await LecteurDeCourbes(base).lire(
      boutiqueId: cibleId,
      role: session.role,
      utilisateurId: session.utilisateurId,
      depuis: depuis,
    );
    if (!mounted) {
      return;
    }
    setState(() {
      _donnees = donnees;
      _chargement = false;
    });
  }

  Future<void> _basculerDemo(bool activer) async {
    final base = ref.read(fournisseurBaseLocale);
    final demo = ServiceDeDemonstration(base);
    if (activer) {
      await demo.creer(ref.read(fournisseurHorloge).maintenant());
    } else {
      await demo.effacer();
    }
    setState(() => _demoActive = activer);
    await _charger();
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Courbes et analyses")),
      body: SafeArea(child: _corps(jetons, marge)),
    );
  }

  Widget _corps(JetonsCouleurs jetons, double marge) {
    if (_chargement || _donnees == null) {
      return const Center(child: CircularProgressIndicator());
    }
    final d = _donnees!;
    return ListView(
      padding: EdgeInsets.all(marge),
      children: [
        Wrap(
          spacing: ESPACE_8,
          runSpacing: ESPACE_8,
          children: [
            ChoiceChip(
              label: const Text("7 jours"),
              selected: _joursFiltre == 7,
              onSelected: (_) {
                setState(() => _joursFiltre = 7);
                _charger();
              },
            ),
            ChoiceChip(
              label: const Text("30 jours"),
              selected: _joursFiltre == 30,
              onSelected: (_) {
                setState(() => _joursFiltre = 30);
                _charger();
              },
            ),
            ChoiceChip(
              label: const Text("Tout"),
              selected: _joursFiltre == 0,
              onSelected: (_) {
                setState(() => _joursFiltre = 0);
                _charger();
              },
            ),
            if (!_demoActive)
              OutlinedButton.icon(
                onPressed: () => _basculerDemo(true),
                icon: const Icon(Icons.science_outlined),
                label: const Text("Créer une démo"),
              ),
            if (_demoActive)
              FilledButton.icon(
                onPressed: () => _basculerDemo(false),
                icon: const Icon(Icons.delete_outline),
                label: const Text("Effacer la démo"),
              ),
          ],
        ),
        const SizedBox(height: ESPACE_16),
        if (d.ventesParJour.isEmpty &&
            d.prixAchatVente.isEmpty &&
            d.pertesParMotif.isEmpty &&
            d.ventesParVendeur.isEmpty)
          const EtatVide(
            icone: NomIcone.courbe,
            titre: "Pas encore de données",
            message: "Ajoutez des ventes ou activez la démo pour voir les courbes.",
          ),
        if (d.ventesParJour.isNotEmpty) ...[
          _titre("Ventes par jour (FCFA)", jetons),
          const SizedBox(height: ESPACE_8),
          _courbeVentes(d.ventesParJour, jetons),
          const SizedBox(height: ESPACE_24),
        ],
        if (d.prixAchatVente.isNotEmpty) ...[
          _titre("Prix d'achat et de vente", jetons),
          const SizedBox(height: ESPACE_8),
          _barresPrix(d.prixAchatVente, jetons),
          const SizedBox(height: ESPACE_24),
        ],
        if (d.pertesParMotif.isNotEmpty) ...[
          _titre("Pertes par motif", jetons),
          const SizedBox(height: ESPACE_8),
          _barresSimples(d.pertesParMotif, jetons.erreur),
          const SizedBox(height: ESPACE_24),
        ],
        if (d.ventesParVendeur.isNotEmpty) ...[
          _titre("Ventes par vendeur (FCFA)", jetons),
          const SizedBox(height: ESPACE_8),
          _barresSimples(d.ventesParVendeur, jetons.succes),
        ],
      ],
    );
  }

  Widget _titre(String texte, JetonsCouleurs jetons) {
    return Text(texte, style: JetonsTypographie.titre3.copyWith(color: jetons.texte));
  }

  Widget _courbeVentes(List<PointDeCourbe> points, JetonsCouleurs jetons) {
    var largeur = MediaQuery.sizeOf(context).width - 48;
    final minLargeur = points.length * 48.0;
    if (minLargeur > largeur) {
      largeur = minLargeur;
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: largeur,
        height: 210,
        child: LineChart(
        LineChartData(
          lineBarsData: [
            LineChartBarData(
              isCurved: true,
              color: jetons.primaire,
              barWidth: 3,
              spots: [
                for (var i = 0; i < points.length; i++)
                  FlSpot(i.toDouble(), points[i].valeur.toDouble()),
              ],
            ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (valeur, meta) {
                  final i = valeur.toInt();
                  if (i < 0 || i >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Text(points[i].libelle, style: const TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _barresPrix(List<ComparaisonDePrix> items, JetonsCouleurs jetons) {
    var largeur = MediaQuery.sizeOf(context).width - 48;
    final minLargeur = items.length * 56.0;
    if (minLargeur > largeur) {
      largeur = minLargeur;
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: largeur,
        height: 200,
        child: BarChart(
        BarChartData(
          barGroups: [
            for (var i = 0; i < items.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(toY: items[i].prixAchat.toDouble(), color: jetons.info),
                  BarChartRodData(toY: items[i].prixVente.toDouble(), color: jetons.succes),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (valeur, meta) {
                  final i = valeur.toInt();
                  if (i < 0 || i >= items.length) {
                    return const SizedBox.shrink();
                  }
                  final nom = items[i].produit;
                  var court = nom;
                  if (court.length > 8) {
                    court = court.substring(0, 8);
                  }
                  return Text(court, style: const TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }

  Widget _barresSimples(List<PointDeCourbe> points, Color couleur) {
    var largeur = MediaQuery.sizeOf(context).width - 48;
    final minLargeur = points.length * 64.0;
    if (minLargeur > largeur) {
      largeur = minLargeur;
    }
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: SizedBox(
        width: largeur,
        height: 180,
        child: BarChart(
        BarChartData(
          barGroups: [
            for (var i = 0; i < points.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(toY: points[i].valeur.toDouble(), color: couleur, width: 18),
                ],
              ),
          ],
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            rightTitles: const AxisTitles(),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                getTitlesWidget: (valeur, meta) {
                  final i = valeur.toInt();
                  if (i < 0 || i >= points.length) {
                    return const SizedBox.shrink();
                  }
                  return Text(points[i].libelle, style: const TextStyle(fontSize: 10));
                },
              ),
            ),
          ),
        ),
      ),
      ),
    );
  }
}
