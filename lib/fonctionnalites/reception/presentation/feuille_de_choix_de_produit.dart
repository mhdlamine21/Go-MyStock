import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/ligne_de_stock_produit.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/controleur_de_livraison.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// cherche un produit du catalogue et le rend avec Navigator.pop
class FeuilleDeChoixDeProduit extends ConsumerStatefulWidget {
  const FeuilleDeChoixDeProduit({super.key});

  @override
  ConsumerState<FeuilleDeChoixDeProduit> createState() => _EtatFeuilleDeChoix();
}

class _EtatFeuilleDeChoix extends ConsumerState<FeuilleDeChoixDeProduit> {
  final TextEditingController _recherche = TextEditingController();
  List<LigneDeStockProduit> _produits = const [];
  String _texte = "";

  @override
  void initState() {
    super.initState();
    _chercher("");
  }

  @override
  void dispose() {
    _recherche.dispose();
    super.dispose();
  }

  void _chercherLeCode(String code) {
    _recherche.text = code;
    _chercher(code);
  }

  Future<void> _chercher(String texte) async {
    _texte = texte;
    final produits = await ref.read(fournisseurControleurDeLivraison.notifier).chercherUnProduit(
      texte,
    );
    // une frappe plus recente a pu arriver pendant la lecture
    if (!mounted || _texte != texte) {
      return;
    }
    setState(() => _produits = produits);
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final hauteur = MediaQuery.sizeOf(context).height * 0.7;
    return SafeArea(
      child: SizedBox(
        height: hauteur,
        child: Padding(
          padding: EdgeInsets.only(
            left: ESPACE_16,
            right: ESPACE_16,
            top: ESPACE_8,
            bottom: MediaQuery.viewInsetsOf(context).bottom,
          ),
          child: Column(
            children: [
              TextField(
                controller: _recherche,
                autofocus: true,
                onChanged: _chercher,
                decoration: InputDecoration(
                  hintText: "Chercher un produit ou un code-barres",
                  suffixIcon: BoutonDeScan(surCode: _chercherLeCode),
                ),
              ),
              const SizedBox(height: ESPACE_8),
              Expanded(
                child: ListView.builder(
                  itemCount: _produits.length,
                  itemBuilder: (context, indice) {
                    final produit = _produits[indice];
                    return ListTile(
                      title: Text(produit.libelle),
                      subtitle: Text(
                        produit.prixDeVente.formater(),
                        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                      ),
                      onTap: () => Navigator.of(context).pop(produit),
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
