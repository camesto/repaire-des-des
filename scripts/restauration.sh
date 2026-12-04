#!/usr/bin/env bash
# Restauration de la boutique dans Docker, à partir du dépôt.
#
# Usage, à la racine du dépôt, après « cp .env.example .env » et avoir rempli .env :
#   bash scripts/restauration.sh [base.sql] [medias.tar.gz]
# Sans argument : la sauvegarde de démonstration la plus récente de sauvegardes/.
# Résultat : la boutique s'ouvre sur http://localhost:8080 et ses e-mails sur http://localhost:8025
set -euo pipefail
export MSYS_NO_PATHCONV=1   # Git Bash sous Windows : ne pas convertir /sauvegardes en C:/...

cd "$(dirname "$0")/.."
[ -f .env ] || { echo "Fichier .env absent : copie .env.example en .env et remplis-le." >&2; exit 1; }
set -a; . ./.env; set +a
: "${WP_ADMIN_PASSWORD:?Renseigne WP_ADMIN_PASSWORD dans .env}"

BASE="${1:-$(ls sauvegardes/base-demo-*.sql | sort | tail -n 1 | xargs -n 1 basename)}"
MEDIAS="${2:-$(ls sauvegardes/medias-demo-*.tar.gz | sort | tail -n 1 | xargs -n 1 basename)}"
echo "Base : $BASE · Médias : $MEDIAS"

# WP-CLI avec 512 Mo de mémoire (128 Mo par défaut : insuffisant pour WooCommerce)
WPCLI="php -d memory_limit=512M /usr/local/bin/wp"
wp() { docker compose run --rm -T cli $WPCLI "$@"; }

# 1. Démarrer la base et le site
docker compose up -d --wait db wordpress
echo "Attente des fichiers WordPress…"
until docker compose exec -T wordpress test -f /var/www/html/wp-config.php; do sleep 2; done

# 2. Importer la base
wp db import "/sauvegardes/$BASE"

# 3. Changer l'adresse du site (données sérialisées : toujours avec wp search-replace)
wp search-replace "$URL_ORIGINE" "$URL_RESTAURATION" --all-tables --skip-columns=guid --report-changed-only

# 4. Remettre les médias et le thème exporté
docker compose run --rm -T cli tar -xzf "/sauvegardes/$MEDIAS" -C wp-content
docker compose run --rm -T cli sh -c 'rm -rf wp-content/themes/twentytwentyfive && cp -r /theme wp-content/themes/twentytwentyfive'

# 5. Extensions nécessaires et traductions
wp option update active_plugins '[]' --format=json
wp plugin install woocommerce woocommerce-gateway-stripe --activate
docker compose run --rm -T cli sh -c 'rm -rf wp-content/plugins/repaire-livraison-offerte && cp -r /extension/repaire-livraison-offerte wp-content/plugins/'
wp plugin activate repaire-livraison-offerte   # notre extension maison (bonus)
# Paiement par carte (facultatif) : clés Stripe de test lues dans .env, jamais écrites dans le dépôt.
# « Paiement optimisé » désactivé : il attend un webhook que Stripe ne peut pas envoyer à localhost.
# Seule la carte est proposée : pas de Klarna, Amazon Pay ni boutons de paiement express (liste du compte Stripe ignorée).
# Stripe garde Link avec la carte : sans lui, le formulaire de carte ne s'affiche pas.
if [ -n "${STRIPE_TEST_PK:-}" ] && [ -n "${STRIPE_TEST_SK:-}" ]; then
  docker compose run --rm -T -e STRIPE_TEST_PK -e STRIPE_TEST_SK cli $WPCLI eval '
    $s = array_merge( (array) get_option( "woocommerce_stripe_settings", array() ), array(
      "enabled" => "yes", "testmode" => "yes", "capture" => "yes",
      "test_publishable_key" => getenv( "STRIPE_TEST_PK" ), "test_secret_key" => getenv( "STRIPE_TEST_SK" ),
      "upe_checkout_experience_enabled" => "yes", "optimized_checkout_element" => "no",
      "pmc_enabled" => "no", "upe_checkout_experience_accepted_payments" => array( "card", "link" ), "express_checkout" => "no" ) );
    update_option( "woocommerce_stripe_settings", $s );
    echo "Carte bancaire Stripe activée (mode test).", PHP_EOL;'
else
  echo "Pas de clés Stripe dans .env : carte non activée, le virement reste disponible."
fi
wp language core install fr_FR --activate
wp language plugin install woocommerce fr_FR
wp language theme install twentytwentyfive fr_FR

# 6. Accès administrateur (le dépôt ne contient aucun mot de passe)
docker compose run --rm -T -e WP_ADMIN_PASSWORD cli sh -c 'php -d memory_limit=512M /usr/local/bin/wp user update 1 --user_pass="$WP_ADMIN_PASSWORD" --skip-email'

# 7. Nettoyage des caches
wp rewrite flush --hard
wp transient delete --all
wp cache flush

echo "Boutique restaurée : $URL_RESTAURATION (compte : admin) · e-mails : http://localhost:8025"
