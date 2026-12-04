#!/usr/bin/env bash
# Sauvegarde de la boutique : la base (export WP-CLI) et les médias (dossier uploads).
#
# Usage, depuis le dossier WordPress (Local : clic droit > Open site shell) :
#   bash /chemin/du/depot/scripts/sauvegarde.sh [dossier_destination]
#
# Destination par défaut : le dossier « sauvegardes » à côté du site, hors du dossier public.
# Sur un serveur, donne un dossier sur un autre disque, par exemple /mnt/sauvegardes/repaire.
set -euo pipefail

WP_PATH="${WP_PATH:-$(pwd)}"
DEST="${1:-$WP_PATH/../sauvegardes}"
JOUR="$(date +%F)"

if [ ! -f "$WP_PATH/wp-config.php" ]; then
  echo "wp-config.php introuvable dans $WP_PATH : lance le script depuis le dossier WordPress." >&2
  exit 1
fi

mkdir -p "$DEST"
DEST="$(cd "$DEST" && pwd)"

# La base : produits, commandes, réglages, pages
wp --path="$WP_PATH" db export "$DEST/base-$JOUR.sql"

# Les médias : images des produits, logo, polices (sans les journaux techniques)
( cd "$WP_PATH/wp-content" && tar -czf "$DEST/medias-$JOUR.tar.gz" --exclude='uploads/wc-logs' --exclude='uploads/*-logs' uploads )

# Rotation facultative : GARDER_JOURS=14 supprime les sauvegardes de plus de 14 jours
if [ -n "${GARDER_JOURS:-}" ]; then
  find "$DEST" -maxdepth 1 \( -name 'base-*.sql' -o -name 'medias-*.tar.gz' \) -mtime +"$GARDER_JOURS" -delete
fi

ls -lh "$DEST/base-$JOUR.sql" "$DEST/medias-$JOUR.tar.gz"
