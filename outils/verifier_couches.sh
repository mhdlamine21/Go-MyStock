#!/usr/bin/env bash
# fait echouer la ci si le domaine importe flutter, firebase ou drift
set -u

dossiers_proteges=(
  "lib/noyau/types"
  "lib/noyau/temps"
  "lib/noyau/securite"
  "lib/fonctionnalites/*/domaine"
)
motifs_interdits="package:flutter/|package:firebase|package:cloud_firestore|package:drift|dart:ui"
nombre_violations=0

for motif_dossier in "${dossiers_proteges[@]}"; do
  for dossier in $motif_dossier; do
    if [ ! -d "$dossier" ]; then
      continue
    fi
    violations=$(grep -rnE "^import .*(${motifs_interdits})" "$dossier" || true)
    if [ -n "$violations" ]; then
      echo "violation de couche dans $dossier :"
      echo "$violations"
      nombre_violations=$((nombre_violations + 1))
    fi
  done
done

# le domaine ne depend ni des donnees ni de la presentation, les donnees ne dependent pas de l'ecran
verifier_sens() {
  local dossiers="$1"
  local motif="$2"
  local message="$3"
  local trouve
  trouve=$(grep -rnE "^import .*fonctionnalites/[a-z_]+/(${motif})/" $dossiers 2>/dev/null || true)
  if [ -n "$trouve" ]; then
    echo "$message :"
    echo "$trouve"
    nombre_violations=$((nombre_violations + 1))
  fi
}

verifier_sens "lib/fonctionnalites/*/domaine" "presentation|donnees" "le domaine importe donnees ou presentation"
verifier_sens "lib/fonctionnalites/*/donnees" "presentation" "les donnees importent la presentation"

if [ "$nombre_violations" -gt 0 ]; then
  exit 1
fi
echo "couches respectees"
