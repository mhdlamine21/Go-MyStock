import "dart:io";

import "package:flutter/material.dart";
import "package:path_provider/path_provider.dart";

import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";

// On copie la photo dans le dossier prive de l'application pour qu'elle reste disponible
// meme si l'utilisateur la supprime de sa galerie. Elle n'est pas envoyee sur le cloud.
Future<String> copierPhotoProduitLocalement(String cheminSource, String identifiant) async {
  final dossierBase = await getApplicationDocumentsDirectory();
  final dossierPhotos = Directory("${dossierBase.path}${Platform.pathSeparator}photos_produits");
  if (!await dossierPhotos.exists()) {
    await dossierPhotos.create(recursive: true);
  }
  final source = File(cheminSource);
  final extension = _extensionDe(cheminSource);
  final destination = File(
    "${dossierPhotos.path}${Platform.pathSeparator}produit_$identifiant$extension",
  );
  await source.copy(destination.path);
  return destination.path;
}

String _extensionDe(String chemin) {
  final point = chemin.lastIndexOf(".");
  if (point < 0 || point < chemin.length - 6) {
    return ".jpg";
  }
  return chemin.substring(point).toLowerCase();
}

// vignette arrondie d'un produit : affiche la photo locale si elle existe, sinon une icone
// au clic, peut ouvrir la photo en plein ecran avec zoom
class VignetteProduit extends StatelessWidget {
  const VignetteProduit({
    super.key,
    required this.cheminPhoto,
    this.taille = 44,
    this.couleurIcone,
    this.autoriserZoom = false,
    this.nomProduit = "",
  });

  final String? cheminPhoto;
  final double taille;
  final Color? couleurIcone;
  final bool autoriserZoom;
  final String nomProduit;

  File? _fichierExistant() {
    final chemin = cheminPhoto;
    if (chemin == null || chemin.trim().isEmpty) {
      return null;
    }
    final fichier = File(chemin);
    if (fichier.existsSync()) {
      return fichier;
    }
    return null;
  }

  void _ouvrirZoom(BuildContext context, File fichier) {
    showDialog<void>(
      context: context,
      builder: (dialogue) => Dialog(
        insetPadding: const EdgeInsets.all(ESPACE_16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (nomProduit.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(ESPACE_16, ESPACE_12, ESPACE_16, 0),
                child: Text(
                  nomProduit,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(dialogue).textTheme.titleMedium,
                ),
              ),
            Flexible(
              child: Padding(
                padding: const EdgeInsets.all(ESPACE_8),
                child: InteractiveViewer(
                  minScale: 1,
                  maxScale: 4,
                  child: Image.file(fichier, fit: BoxFit.contain),
                ),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogue).pop(),
              child: const Text("Fermer"),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    final fichier = _fichierExistant();
    final teinte = couleurIcone ?? jetons.primaireTexte;

    Widget contenu;
    if (fichier != null) {
      contenu = ClipRRect(
        borderRadius: BorderRadius.circular(RAYON_CHAMP),
        child: Image.file(
          fichier,
          width: taille,
          height: taille,
          fit: BoxFit.cover,
          errorBuilder: (_, _, _) => _iconeParDefaut(jetons, teinte),
        ),
      );
    } else {
      contenu = _iconeParDefaut(jetons, teinte);
    }

    if (fichier != null && autoriserZoom) {
      return InkWell(
        borderRadius: BorderRadius.circular(RAYON_CHAMP),
        onTap: () => _ouvrirZoom(context, fichier),
        child: contenu,
      );
    }
    return contenu;
  }

  Widget _iconeParDefaut(JetonsCouleurs jetons, Color teinte) {
    return Container(
      width: taille,
      height: taille,
      decoration: BoxDecoration(
        color: jetons.fond,
        borderRadius: BorderRadius.circular(RAYON_CHAMP),
      ),
      child: Icon(
        Icons.inventory_2_outlined,
        color: teinte,
        size: taille * 0.52,
      ),
    );
  }
}
