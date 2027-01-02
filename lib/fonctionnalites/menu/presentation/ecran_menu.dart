import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

import "package:go_mystock/fonctionnalites/authentification/donnees/service_biometrie.dart";
import "package:go_mystock/fonctionnalites/authentification/presentation/libelles_de_role.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/ecran_de_cloture.dart";
import "package:go_mystock/fonctionnalites/cloture/presentation/ecran_de_l_historique_des_clotures.dart";
import "package:go_mystock/fonctionnalites/credit/presentation/ecran_cahier_de_credit.dart";
import "package:go_mystock/fonctionnalites/configuration/presentation/ecran_des_parametres.dart";
import "package:go_mystock/fonctionnalites/export_excel/presentation/ecran_export_excel.dart";
import "package:go_mystock/fonctionnalites/importation/presentation/ecran_d_import.dart";
import "package:go_mystock/fonctionnalites/inventaire/presentation/ecran_gestion_inventaires.dart";
import "package:go_mystock/fonctionnalites/journal/presentation/ecran_du_journal.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/ecran_de_l_historique_des_pertes.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/ecran_des_courbes.dart";
import "package:go_mystock/fonctionnalites/reception/presentation/ecran_de_livraison.dart";
import "package:go_mystock/fonctionnalites/rapports/presentation/ecran_de_rapports.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/carte_de_synchro.dart";
import "package:go_mystock/fonctionnalites/synchronisation/presentation/ecran_de_synchro.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/ecran_des_utilisateurs.dart";
import "package:go_mystock/fonctionnalites/utilisateurs/presentation/feuille_de_changement_de_code.dart";
import "package:go_mystock/fonctionnalites/ventes/presentation/ecran_d_historique.dart";
import "package:go_mystock/noyau/composants/avatar_utilisateur.dart";
import "package:go_mystock/noyau/composants/etat_vide.dart";
import "package:go_mystock/noyau/composants/icone_go_mystock.dart";
import "package:go_mystock/noyau/composants/nom_icone.dart";
import "package:go_mystock/noyau/injection/fournisseurs.dart";
import "package:go_mystock/noyau/navigation/verrouilleur_de_session.dart";
import "package:go_mystock/noyau/securite/politique_de_permissions.dart";
import "package:go_mystock/noyau/securite/role.dart";
import "package:go_mystock/noyau/theme/jetons_couleurs.dart";
import "package:go_mystock/noyau/theme/jetons_espacements.dart";
import "package:go_mystock/noyau/theme/jetons_typographie.dart";

// le menu regroupera profil, parametres, rapports et synchro : pour l'instant historique et verrou
class EcranMenu extends ConsumerWidget {
  const EcranMenu({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(fournisseurSession);
    if (session == null) {
      return const EtatVide(
        icone: NomIcone.cadenas,
        titre: "Session fermée",
        message: "Reconnectez-vous pour continuer.",
      );
    }
    final jetons = context.jetons;
    return ListView(
      padding: const EdgeInsets.all(ESPACE_16),
      children: [
        Row(
          children: [
            AvatarUtilisateur(nom: session.nomAffiche, taille: 56),
            const SizedBox(width: ESPACE_12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    session.nomAffiche,
                    style: JetonsTypographie.titre2.copyWith(color: jetons.texte),
                  ),
                  Text(
                    LibellesDeRole.pour(session.role),
                    style: JetonsTypographie.corpsPetit.copyWith(color: jetons.texteDoux),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: ESPACE_24),
        const CarteDeSynchro(),
        const SizedBox(height: ESPACE_16),
        if (PolitiqueDePermissions.autorise(session.role, Permission.vendre)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.recu, couleur: jetons.texteDoux),
            title: const Text("Ventes du jour"),
            subtitle: const Text("Consulter les ventes et annuler une erreur"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLHistorique(context),
          ),
          const SizedBox(height: ESPACE_16),
          ListTile(
            leading: IconeGoMyStock(NomIcone.especes, couleur: jetons.texteDoux),
            title: const Text("Clôture de caisse"),
            subtitle: const Text("Compter le tiroir et voir l'écart"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLaCloture(context),
          ),
          const SizedBox(height: ESPACE_16),
          ListTile(
            leading: IconeGoMyStock(NomIcone.utilisateurs, couleur: jetons.texteDoux),
            title: const Text("Cahier de crédit"),
            subtitle: const Text("Suivre les dettes et paiements clients"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLeCahierDeCredit(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.vendre) ||
            PolitiqueDePermissions.autorise(session.role, Permission.declarerPerte)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.rapports, couleur: jetons.texteDoux),
            title: const Text("Rapports"),
            subtitle: const Text("Ventes par période, pertes par motif"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLesRapports(context),
          ),
          const SizedBox(height: ESPACE_16),
          ListTile(
            leading: IconeGoMyStock(NomIcone.courbe, couleur: jetons.texteDoux),
            title: const Text("Courbes et démonstration"),
            subtitle: const Text("Ventes, prix, pertes et mode démo séparé"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLesCourbes(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        ListTile(
          leading: IconeGoMyStock(NomIcone.inventaire, couleur: jetons.texteDoux),
          title: const Text("Gestion des inventaires"),
          subtitle: const Text("Vérifications programmées et écarts"),
          trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
          onTap: () => _ouvrirLesInventaires(context),
        ),
        const SizedBox(height: ESPACE_16),
        if (PolitiqueDePermissions.autorise(session.role, Permission.receptionner)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.reception, couleur: jetons.texteDoux),
            title: const Text("Bon de livraison"),
            subtitle: const Text("Recevoir plusieurs produits d'un coup"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLaLivraison(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.creerOuModifierProduit)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.importer, couleur: jetons.texteDoux),
            title: const Text("Importer des produits"),
            subtitle: const Text("Depuis un fichier CSV ou Excel"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLImport(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.declarerPerte)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.perte, couleur: jetons.texteDoux),
            title: const Text("Historique des pertes"),
            subtitle: const Text("Qui a déclaré quoi, quand et pourquoi"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLHistoriqueDesPertes(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.consulterClotures)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.calendrier, couleur: jetons.texteDoux),
            title: const Text("Historique des clôtures"),
            subtitle: const Text("Écart de caisse jour par jour"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLHistoriqueDesClotures(context),
          ),
          const SizedBox(height: ESPACE_16),
          ListTile(
            leading: IconeGoMyStock(NomIcone.horloge, couleur: jetons.texteDoux),
            title: const Text("Journal d'activité"),
            subtitle: const Text("Qui a fait quoi et quand"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLeJournal(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.gererSynchronisation)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.synchro, couleur: jetons.texteDoux),
            title: const Text("Synchronisation"),
            subtitle: const Text("Opérations en attente, bloquées ou écartées"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLaSynchro(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (session.role == Role.gerant) ...[
          ListTile(
            leading: const Icon(Icons.table_view_outlined),
            title: const Text("Exporter en Excel"),
            subtitle: const Text("Données filtrées par période, personne et client"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const EcranExportExcel()),
            ),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.gererUtilisateurs)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.utilisateurs, couleur: jetons.texteDoux),
            title: const Text("Équipe"),
            subtitle: const Text("Ajouter un compte, désactiver, nouveau code"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLEquipe(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        if (PolitiqueDePermissions.autorise(session.role, Permission.gererParametres)) ...[
          ListTile(
            leading: IconeGoMyStock(NomIcone.parametres, couleur: jetons.texteDoux),
            title: const Text("Paramètres"),
            subtitle: const Text("Nom de la boutique, verrouillage automatique"),
            trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
            onTap: () => _ouvrirLesParametres(context),
          ),
          const SizedBox(height: ESPACE_16),
        ],
        _InterrupteurBiometrie(utilisateurId: session.utilisateurId),
        const SizedBox(height: ESPACE_8),
        ListTile(
          leading: IconeGoMyStock(NomIcone.codePin, couleur: jetons.texteDoux),
          title: const Text("Changer mon code"),
          trailing: IconeGoMyStock(NomIcone.flecheDroite, couleur: jetons.texteDoux),
          onTap: () => _ouvrirLeChangementDeCode(context),
        ),
        const SizedBox(height: ESPACE_16),
        OutlinedButton(
          onPressed: () => _verrouiller(ref),
          child: const Text("Verrouiller la caisse"),
        ),
      ],
    );
  }

  void _ouvrirLHistorique(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDHistorique()),
    );
  }

  void _ouvrirLHistoriqueDesClotures(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeLHistoriqueDesClotures()),
    );
  }

  void _ouvrirLeJournal(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDuJournal()),
    );
  }

  void _ouvrirLesParametres(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDesParametres()),
    );
  }

  void _ouvrirLaCloture(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeCloture()),
    );
  }

  void _ouvrirLeCahierDeCredit(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranCahierDeCredit()),
    );
  }

  void _ouvrirLesRapports(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeRapports()),
    );
  }

  void _ouvrirLesCourbes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDesCourbes()),
    );
  }

  void _ouvrirLesInventaires(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranGestionInventaires()),
    );
  }

  void _ouvrirLaLivraison(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeLivraison()),
    );
  }

  void _ouvrirLImport(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDImport()),
    );
  }

  void _ouvrirLHistoriqueDesPertes(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeLHistoriqueDesPertes()),
    );
  }

  void _ouvrirLaSynchro(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDeSynchro()),
    );
  }

  void _ouvrirLEquipe(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const EcranDesUtilisateurs()),
    );
  }

  void _ouvrirLeChangementDeCode(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const FeuilleDeChangementDeCode(),
    );
  }

  // la session est fermee et la prochaine ouverture reprend sur l'accueil
  void _verrouiller(WidgetRef ref) {
    VerrouilleurDeSession.verrouiller(ref);
  }
}

class _InterrupteurBiometrie extends ConsumerStatefulWidget {
  const _InterrupteurBiometrie({required this.utilisateurId});

  final String utilisateurId;

  @override
  ConsumerState<_InterrupteurBiometrie> createState() => _EtatInterrupteurBiometrie();
}

class _EtatInterrupteurBiometrie extends ConsumerState<_InterrupteurBiometrie> {
  bool _active = false;
  bool _charge = false;

  @override
  void initState() {
    super.initState();
    Future.microtask(_charger);
  }

  Future<void> _charger() async {
    final active = await ref
        .read(fournisseurServiceBiometrie)
        .estActiveePour(widget.utilisateurId);
    if (!mounted) {
      return;
    }
    setState(() {
      _active = active;
      _charge = true;
    });
  }

  Future<void> _basculer(bool valeur) async {
    final service = ref.read(fournisseurServiceBiometrie);
    if (valeur) {
      final disponible = await service.estDisponible();
      if (!disponible) {
        if (!mounted) {
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Empreinte ou visage indisponible sur cet appareil."),
          ),
        );
        return;
      }
    }
    await service.definirPour(widget.utilisateurId, valeur);
    if (!mounted) {
      return;
    }
    setState(() => _active = valeur);
  }

  @override
  Widget build(BuildContext context) {
    if (!_charge) {
      return const SizedBox.shrink();
    }
    return SwitchListTile(
      contentPadding: EdgeInsets.zero,
      secondary: const Icon(Icons.fingerprint),
      title: const Text("Empreinte ou visage"),
      subtitle: const Text("Le code secret reste toujours possible."),
      value: _active,
      onChanged: _basculer,
    );
  }
}
