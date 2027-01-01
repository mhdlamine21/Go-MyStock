import "package:flutter/material.dart";

import "package:go_mystock/noyau/types/unite_de_saisie.dart";

class ChoixDesUnites extends StatelessWidget {
  const ChoixDesUnites({
    super.key,
    required this.famille,
    required this.cochees,
    required this.unitePrix,
    required this.surUnites,
    required this.surUnitePrix,
  });

  final FamilleDUnite famille;
  final Set<UniteDeSaisie> cochees;
  final UniteDeSaisie unitePrix;
  final ValueChanged<Set<UniteDeSaisie>> surUnites;
  final ValueChanged<UniteDeSaisie> surUnitePrix;

  @override
  Widget build(BuildContext context) {
    final unites = UniteDeSaisie.pour(famille);
    if (unites.length < 2) {
      return const SizedBox.shrink();
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 12),
        const Text("Je vends en :"),
        Wrap(
          spacing: 8,
          children: [
            for (final unite in unites)
              FilterChip(
                label: Text(unite.symbole),
                selected: cochees.contains(unite),
                onSelected: (choisie) {
                  final suite = {...cochees};
                  if (choisie) {
                    suite.add(unite);
                  } else if (suite.length > 1) {
                    suite.remove(unite);
                  }
                  surUnites(suite);
                },
              ),
          ],
        ),
        DropdownButtonFormField<UniteDeSaisie>(
          key: ValueKey(unitePrix),
          initialValue: unitePrix,
          decoration: const InputDecoration(labelText: "Mon prix est pour 1"),
          items: [
            for (final unite in unites)
              DropdownMenuItem(value: unite, child: Text(unite.symbole)),
          ],
          onChanged: (unite) {
            if (unite != null) {
              surUnitePrix(unite);
            }
          },
        ),
      ],
    );
  }
}
