import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";
import "package:image_picker/image_picker.dart";

import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_modification.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/demande_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/fiche_de_produit.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/reglage_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/domaine/entites/unite_de_base.dart";
import "package:go_mystock/fonctionnalites/catalogue/donnees/depot_de_reglages_de_vente.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/champ_categorie.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/choix_des_unites.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/controleur_de_stock.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/liste_des_lots.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/saisies_de_catalogue.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/section_conditionnements.dart";
import "package:go_mystock/fonctionnalites/catalogue/presentation/vignette_produit.dart";
import "package:go_mystock/fonctionnalites/scan/domaine/services/codes_qr.dart";
import "package:go_mystock/fonctionnalites/scan/donnees/generateur_d_etiquettes_pdf.dart";
import "package:go_mystock/fonctionnalites/scan/presentation/bouton_de_scan.dart";
import "package:printing/printing.dart";
import "package:go_mystock/noyau/composants/bandeau_erreur.dart";
import "package:go_mystock/noyau/composants/bouton_principal.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/garde_verrouillage.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/types/montant.dart";
import "package:go_mystock/noyau/types/unite_de_saisie.dart";

// page de creation ou, avec une fiche, de modification : un produit simple
// les variantes viendront dans un module suivant
class FormulaireDeProduit extends ConsumerStatefulWidget {
  const FormulaireDeProduit({super.key, this.fiche});

  final FicheDeProduit? fiche;

  @override
  ConsumerState<FormulaireDeProduit> createState() => _EtatFormulaireDeProduit();
}

class _EtatFormulaireDeProduit extends ConsumerState<FormulaireDeProduit> {
  final TextEditingController _nom = TextEditingController();
  final TextEditingController _categorie = TextEditingController();
  final TextEditingController _prix = TextEditingController();
  final TextEditingController _prixMinimum = TextEditingController();
  final TextEditingController _codeBarres = TextEditingController();
  final TextEditingController _seuil = TextEditingController();
  UniteDeBase _unite = UniteDeBase.piece;
  Set<UniteDeSaisie> _cochees = {};
  UniteDeSaisie? _unitePrix;
  UniteDeSaisie? _uniteSeuil;
  bool _aDateExpiration = false;
  String? _cheminPhoto;

  Future<void> _choisirPhoto(ImageSource source) async {
    try {
      final image = await GardeVerrouillage.executer(
        () => ImagePicker().pickImage(
          source: source,
          maxWidth: 800,
          maxHeight: 800,
          imageQuality: 80,
        ),
      );
      if (image == null) {
        return;
      }
      final id = ref.read(fournisseurGenerateurDIdentifiants).suivant();
      final copie = await copierPhotoProduitLocalement(image.path, id);
      if (!mounted) {
        return;
      }
      setState(() {
        _cheminPhoto = copie;
      });
    } on Object {
      if (!mounted) {
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Impossible d'ajouter la photo. Réessayez.")),
      );
    }
  }

  UniteDeSaisie get _prixPour => _unitePrix ?? _unite.uniteDePrix;
  UniteDeSaisie get _seuilPour => _uniteSeuil ?? _unite.uniteDePrix;

  Set<UniteDeSaisie> get _unitesDeVente {
    if (_cochees.isEmpty) {
      return {_unite.uniteDePrix};
    }
    return _cochees;
  }

  Future<void> _chargerLeReglage(String declinaisonId) async {
    final reglage = await ref.read(fournisseurReglagesDeVente).lire(declinaisonId);
    if (reglage == null || !mounted) {
      return;
    }
    setState(() {
      _cochees = reglage.unites.toSet();
      _unitePrix = reglage.unitePrix;
      _aDateExpiration = reglage.aDateExpiration;
      for (final champ in [_prix, _prixMinimum]) {
        final francs = int.tryParse(champ.text);
        if (francs != null) {
          final converti = _unite.uniteDePrix.convertirPrix(francs, reglage.unitePrix);
          if (converti != null) {
            champ.text = "$converti";
          }
        }
      }
    });
  }

  Montant? _versReference(Montant? saisi) {
    if (saisi == null) {
      return null;
    }
    final francs = _prixPour.convertirPrix(saisi.francs, _unite.uniteDePrix);
    if (francs == null) {
      return null;
    }
    return Montant(francs);
  }
  String? _erreurDeNom;
  String? _erreurDePrix;
  String? _erreurDeSeuil;
  String? _erreurGenerale;
  bool _estEnEnvoi = false;

  bool get _estEnModification => widget.fiche != null;

  @override
  void initState() {
    super.initState();
    final fiche = widget.fiche;
    if (fiche == null) {
      return;
    }
    _nom.text = fiche.nom;
    _categorie.text = fiche.categorie ?? "";
    _prix.text = "${fiche.prixDeVente.francs}";
    final minimum = fiche.prixMinimum;
    if (minimum != null) {
      _prixMinimum.text = "${minimum.francs}";
    }
    _codeBarres.text = fiche.codeBarres ?? "";
    _unite = fiche.unite;
    _cheminPhoto = fiche.cheminPhoto;
    final seuil = fiche.seuilDAlerte;
    if (seuil != null) {
      _seuil.text = SaisiesDeCatalogue.texteDeQuantite(seuil, fiche.unite);
    }
    _chargerLeReglage(fiche.declinaisonId);
  }

  @override
  void dispose() {
    _nom.dispose();
    _categorie.dispose();
    _prix.dispose();
    _prixMinimum.dispose();
    _codeBarres.dispose();
    _seuil.dispose();
    super.dispose();
  }

  String get _libelleDuPrix {
    return "Prix demandé au client, pour 1 ${_prixPour.symbole} (FCFA)";
  }

  Future<void> _enregistrer() async {
    final session = ref.read(fournisseurSession);
    if (session == null || _estEnEnvoi) {
      return;
    }
    final prixSaisi = SaisiesDeCatalogue.montant(_prix.text);
    final prix = _versReference(prixSaisi);
    final texteMinimum = _prixMinimum.text.trim();
    final minimum = _versReference(SaisiesDeCatalogue.montant(texteMinimum));
    final texteSeuil = _seuil.text.trim();
    int? seuilEnBase;
    if (texteSeuil.isNotEmpty) {
      if (RegExp(r"^0+$").hasMatch(texteSeuil)) {
        seuilEnBase = 0;
      } else {
        seuilEnBase = _seuilPour.enBase(texteSeuil);
      }
    }
    setState(() {
      _erreurDeNom = null;
      _erreurDePrix = null;
      _erreurDeSeuil = null;
      _erreurGenerale = null;
      if (_nom.text.trim().isEmpty) {
        _erreurDeNom = "Donnez un nom au produit";
      }
      if (prix == null || !prix.estPositif) {
        _erreurDePrix = "Saisissez un prix supérieur à 0";
      }
      if (prixSaisi != null && prix == null) {
        _erreurDePrix = "Ce prix ne tombe pas juste. Arrondissez-le.";
      }
      if (texteMinimum.isNotEmpty && minimum == null) {
        _erreurDePrix = "Prix minimum invalide";
      }
      if (texteSeuil.isNotEmpty && seuilEnBase == null) {
        _erreurDeSeuil = "Saisissez un nombre valide";
      }
    });
    if (_erreurDeNom != null || _erreurDePrix != null || _erreurDeSeuil != null) {
      return;
    }
    setState(() => _estEnEnvoi = true);
    final controleur = ref.read(fournisseurControleurDeStock.notifier);
    final fiche = widget.fiche;
    final reglage = ReglageDeVente(
      unites: _unitesDeVente.toList(),
      unitePrix: _prixPour,
      aDateExpiration: _aDateExpiration,
    );
    String? message;
    String? nouvelleDeclinaisonId;
    if (fiche == null) {
      final res = await controleur.creerProduitAvecId(
        DemandeDeProduit(
          boutiqueId: session.boutiqueId,
          role: session.role,
          nom: _nom.text,
          unite: _unite,
          prixDeVente: prix!,
          categorie: _categorie.text,
          codeBarres: _codeBarres.text,
          seuilDAlerte: seuilEnBase,
          auteurId: session.utilisateurId,
          cheminPhoto: _cheminPhoto,
        ),
        reglage: reglage,
      );
      message = res.erreur;
      nouvelleDeclinaisonId = res.declinaisonId;
    } else {
      message = await controleur.modifierProduit(
        DemandeDeModification(
          declinaisonId: fiche.declinaisonId,
          boutiqueId: session.boutiqueId,
          role: session.role,
          nom: _nom.text,
          prixDeVente: prix!,
          prixMinimum: minimum,
          categorie: _categorie.text,
          codeBarres: _codeBarres.text,
          seuilDAlerte: seuilEnBase,
          auteurId: session.utilisateurId,
          cheminPhoto: _cheminPhoto,
        ),
        reglage: reglage,
      );
    }
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop(nouvelleDeclinaisonId);
      return;
    }
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
  }

  Future<void> _archiver() async {
    final fiche = widget.fiche;
    if (fiche == null || _estEnEnvoi) {
      return;
    }
    final confirme = await showDialog<bool>(
      context: context,
      builder: (contexteDuDialogue) => AlertDialog(
        title: const Text("Archiver ce produit ?"),
        content: Text(
          "« ${fiche.nom} » n'apparaîtra plus à la caisse ni dans le stock. "
          "Son historique de ventes est conservé.",
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(contexteDuDialogue).pop(false),
            child: const Text("Annuler"),
          ),
          TextButton(
            onPressed: () => Navigator.of(contexteDuDialogue).pop(true),
            child: const Text("Archiver"),
          ),
        ],
      ),
    );
    if (confirme != true || !mounted) {
      return;
    }
    setState(() {
      _estEnEnvoi = true;
      _erreurGenerale = null;
    });
    final message = await ref.read(fournisseurControleurDeStock.notifier).archiverProduit(fiche);
    if (!mounted) {
      return;
    }
    if (message == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _estEnEnvoi = false;
      _erreurGenerale = message;
    });
  }

  @override
  Widget build(BuildContext context) {
    final message = _erreurGenerale;
    var titre = "Nouveau produit";
    var libelleDuBouton = "Enregistrer le produit";
    if (_estEnModification) {
      titre = "Modifier le produit";
      libelleDuBouton = "Enregistrer les modifications";
    }
    return Scaffold(
      appBar: AppBar(title: Text(titre)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: ListView(
              padding: const EdgeInsets.all(ESPACE_16),
              children: [
                Row(
                  children: [
                    VignetteProduit(
                      cheminPhoto: _cheminPhoto,
                      taille: 72,
                      autoriserZoom: true,
                      nomProduit: _nom.text.trim(),
                    ),
                    const SizedBox(width: ESPACE_12),
                    Expanded(
                      child: Wrap(
                        spacing: ESPACE_8,
                        runSpacing: ESPACE_4,
                        children: [
                          OutlinedButton.icon(
                            onPressed: () => _choisirPhoto(ImageSource.camera),
                            icon: const Icon(Icons.photo_camera_outlined, size: 18),
                            label: const Text("Prendre une photo"),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => _choisirPhoto(ImageSource.gallery),
                            icon: const Icon(Icons.photo_library_outlined, size: 18),
                            label: const Text("Galerie"),
                          ),
                          if (_cheminPhoto != null)
                            TextButton.icon(
                              onPressed: () => setState(() => _cheminPhoto = null),
                              icon: const Icon(Icons.delete_outline, size: 18),
                              label: const Text("Retirer"),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: ESPACE_12),
                TextField(
                  controller: _nom,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: "Nom du produit",
                    errorText: _erreurDeNom,
                  ),
                ),
                const SizedBox(height: ESPACE_12),
                ChampCategorie(controleur: _categorie),
                const SizedBox(height: ESPACE_12),
                DropdownButtonFormField<UniteDeBase>(
                  initialValue: _unite,
                  decoration: const InputDecoration(labelText: "Type de produit"),
                  items: const [
                    DropdownMenuItem(value: UniteDeBase.piece, child: Text("À la pièce")),
                    DropdownMenuItem(value: UniteDeBase.gramme, child: Text("Au poids")),
                    DropdownMenuItem(value: UniteDeBase.millilitre, child: Text("Liquide")),
                    DropdownMenuItem(value: UniteDeBase.centimetre, child: Text("En longueur")),
                  ],
                  onChanged: _surType,
                ),
                ChoixDesUnites(
                  famille: _unite.uniteDePrix.famille,
                  cochees: _unitesDeVente,
                  unitePrix: _prixPour,
                  surUnites: (unites) => setState(() => _cochees = unites),
                  surUnitePrix: (unite) => setState(() => _unitePrix = unite),
                ),
                if (_estEnModification) ...[
                  const SizedBox(height: ESPACE_4),
                  const Text("L'unité ne peut plus changer : le stock est déjà compté avec."),
                ],
                const SizedBox(height: ESPACE_12),
                TextField(
                  controller: _prix,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: _libelleDuPrix,
                    errorText: _erreurDePrix,
                  ),
                ),
                if (_estEnModification) ...[
                  const SizedBox(height: ESPACE_12),
                  TextField(
                    controller: _prixMinimum,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: "Prix minimum (facultatif)"),
                  ),
                ],
                const SizedBox(height: ESPACE_12),
                TextField(
                  controller: _codeBarres,
                  decoration: InputDecoration(
                    labelText: "Code-barres ou QR (facultatif)",
                    suffixIcon: BoutonDeScan(surCode: (code) => _codeBarres.text = code),
                  ),
                ),
                const SizedBox(height: ESPACE_4),
                Wrap(
                  spacing: ESPACE_8,
                  children: [
                    if (_codeBarres.text.trim().isEmpty)
                      TextButton.icon(
                        onPressed: () {
                          final id = ref.read(fournisseurGenerateurDIdentifiants).suivant();
                          setState(() => _codeBarres.text = creerCodeProduitQr(id));
                        },
                        icon: const Icon(Icons.qr_code_2),
                        label: const Text("Créer un QR code"),
                      ),
                    if (_codeBarres.text.trim().isNotEmpty)
                      TextButton.icon(
                        onPressed: () async {
                          var nomEtiquette = _nom.text.trim();
                          if (nomEtiquette.isEmpty) {
                            nomEtiquette = "Produit";
                          }
                          final octets = await genererPdfEtiquettes([
                            EtiquetteQr(
                              nom: nomEtiquette,
                              code: _codeBarres.text.trim(),
                            ),
                          ]);
                          await GardeVerrouillage.executer(
                            () => Printing.layoutPdf(
                              onLayout: (_) async => octets,
                              name: "etiquette_produit.pdf",
                            ),
                          );
                        },
                        icon: const Icon(Icons.print_outlined),
                        label: const Text("Imprimer l'étiquette"),
                      ),
                  ],
                ),
                const SizedBox(height: ESPACE_12),
                if (UniteDeSaisie.pour(_unite.uniteDePrix.famille).length > 1) ...[
                  Wrap(
                    spacing: ESPACE_8,
                    children: [
                      for (final option in UniteDeSaisie.pour(_unite.uniteDePrix.famille))
                        ChoiceChip(
                          label: Text(option.symbole),
                          selected: option == _seuilPour,
                          onSelected: (_) => setState(() => _uniteSeuil = option),
                        ),
                    ],
                  ),
                  const SizedBox(height: ESPACE_8),
                ],
                TextField(
                  controller: _seuil,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: "Alerte quand le stock descend à (facultatif)",
                    helperText: _aideDuSeuil(),
                    errorText: _erreurDeSeuil,
                  ),
                ),
                const SizedBox(height: ESPACE_8),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text("Ce produit a une date d'expiration"),
                  subtitle: const Text("La date sera obligatoire à chaque réception."),
                  value: _aDateExpiration,
                  onChanged: (valeur) => setState(() => _aDateExpiration = valeur ?? false),
                ),
                const SizedBox(height: ESPACE_16),
                if (message != null) ...[
                  BandeauErreur(message: message),
                  const SizedBox(height: ESPACE_12),
                ],
                BoutonPrincipal(
                  libelle: libelleDuBouton,
                  estEnChargement: _estEnEnvoi,
                  auClic: _enregistrer,
                ),
                if (_estEnModification) ...[
                  SectionConditionnements(fiche: widget.fiche!),
                  ListeDesLots(fiche: widget.fiche!),
                  const SizedBox(height: ESPACE_12),
                  TextButton(
                    onPressed: _archiver,
                    child: const Text("Archiver ce produit"),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  // le type est fixe a la creation : le stock est deja compte avec
  ValueChanged<UniteDeBase?>? get _surType {
    if (_estEnModification) {
      return null;
    }
    return (choix) {
      if (choix != null) {
        setState(() {
          _unite = choix;
          _cochees = {};
          _unitePrix = null;
          _uniteSeuil = null;
        });
      }
    };
  }

  String _aideDuSeuil() {
    return "En ${_seuilPour.symbole}";
  }
}
