import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/domaine/entites/utilisateur.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/champ_de_code.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/controleur_des_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/etat_des_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/feuille_de_creation_d_utilisateur.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/feuille_de_gestion_d_utilisateur.dart";
import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/composants/pastille_statut.dart";
import "package:go_mystock/noyau/composants/squelette.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/classe_de_largeur.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// equipe de la boutique : reserve au gerant
class EcranDesUtilisateurs extends ConsumerStatefulWidget {
  const EcranDesUtilisateurs({super.key});

  @override
  ConsumerState<EcranDesUtilisateurs> createState() => _EtatEcranDesUtilisateurs();
}

class _EtatEcranDesUtilisateurs extends ConsumerState<EcranDesUtilisateurs> {
  @override
  void initState() {
    super.initState();
    Future.microtask(() => ref.read(fournisseurControleurDesUtilisateurs.notifier).charger());
  }

  void _ouvrirUneFeuille(Widget feuille) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => feuille,
    );
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(fournisseurSession);
    if (session == null ||
        !PolitiqueDePermissions.autorise(session.role, Permission.gererUtilisateurs)) {
      return const Scaffold(
        body: EtatVide(
          icone: NomIcone.cadenas,
          titre: "Réservé au gérant",
          message: "Seul le gérant peut gérer les comptes de l'équipe.",
        ),
      );
    }
    ref.listen<EtatDesUtilisateurs>(fournisseurControleurDesUtilisateurs, (_, nouveau) {
      final succes = nouveau.messageDeSucces;
      if (succes != null) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(succes)));
        ref.read(fournisseurControleurDesUtilisateurs.notifier).effacerMessages();
      }
    });
    final etat = ref.watch(fournisseurControleurDesUtilisateurs);
    final marge = ClasseDeLargeur.depuisLargeur(MediaQuery.sizeOf(context).width).margeEcran;
    return Scaffold(
      appBar: AppBar(title: const Text("Équipe")),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _ouvrirUneFeuille(const FeuilleDeCreationDUtilisateur()),
        icon: IconeGoMyStock(NomIcone.ajouter, couleur: context.jetons.surPrimaire),
        label: const Text("Ajouter un compte"),
      ),
      body: Padding(
        padding: EdgeInsets.all(marge),
        child: _liste(etat, session.utilisateurId),
      ),
    );
  }

  Widget _liste(EtatDesUtilisateurs etat, String utilisateurConnecteId) {
    if (etat.estEnChargement) {
      return ListView(
        children: const [
          Squelette(hauteur: 64),
          SizedBox(height: ESPACE_8),
          Squelette(hauteur: 64),
        ],
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.only(bottom: 88),
      itemCount: etat.utilisateurs.length,
      separatorBuilder: (_, _) => const SizedBox(height: ESPACE_8),
      itemBuilder: (_, index) {
        final utilisateur = etat.utilisateurs[index];
        VoidCallback? auClic;
        if (peutEtreGere(utilisateur, utilisateurConnecteId)) {
          auClic = () => _ouvrirUneFeuille(FeuilleDeGestionDUtilisateur(utilisateur: utilisateur));
        }
        return _TuileDUtilisateur(
          utilisateur: utilisateur,
          auClic: auClic,
          estSansCode: etat.identifiantsSansCode.contains(utilisateur.id),
        );
      },
    );
  }
}

class _TuileDUtilisateur extends StatelessWidget {
  const _TuileDUtilisateur({
    required this.utilisateur,
    required this.auClic,
    required this.estSansCode,
  });

  final Utilisateur utilisateur;
  final VoidCallback? auClic;
  final bool estSansCode;

  @override
  Widget build(BuildContext context) {
    final jetons = context.jetons;
    return Material(
      color: jetons.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        side: BorderSide(color: jetons.bordure),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(RAYON_CARTE),
        onTap: auClic,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 64),
          child: Padding(
            padding: const EdgeInsets.all(ESPACE_12),
            child: Row(
              children: [
                AvatarUtilisateur(nom: utilisateur.nom, taille: 40),
                const SizedBox(width: ESPACE_12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        utilisateur.nom,
                        style: JetonsTypographie.titre3.copyWith(color: jetons.texte),
                      ),
                      Text(
                        LibellesDeRole.pour(utilisateur.role),
                        style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                      ),
                    ],
                  ),
                ),
                if (estSansCode) ...[
                  const SizedBox(width: ESPACE_8),
                  const PastilleStatut(texte: "Code à définir", type: TypeDePastille.avertissement),
                ],
                if (!utilisateur.estActif) ...[
                  const SizedBox(width: ESPACE_8),
                  const PastilleStatut(texte: "Désactivé", type: TypeDePastille.neutre),
                ],
                if (auClic != null) ...[
                  const SizedBox(width: ESPACE_8),
                  IconeGoMyStock(NomIcone.chevronDroite, couleur: jetons.texteDoux),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
