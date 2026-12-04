# Le Repaire des Dés · boutique WooCommerce

Boutique **fictive** de jeux de société à Rennes, faite pour le projet B3.2 (IRIS, M1). Tous les noms, adresses, e-mails et coordonnées bancaires sont inventés.

- Charte : `charte/` (logo PNG transparent, crème `#FFF4E4`, vert forêt `#24483B`, ocre `#B88A4D`, Bricolage Grotesque et Source Sans 3, tutoiement).
- Note de cadrage : [NOTE.md](NOTE.md).
- WordPress 7.1.5, WooCommerce 11.3.1, thème en blocs Twenty Twenty-Five modifié (`theme/`).

| Accueil | Téléphone (390 px) | Fiche produit |
| --- | --- | --- |
| ![Accueil](captures/01-accueil.jpg) | ![Vue téléphone](captures/02-vue-telephone.jpg) | ![Fiche produit](captures/03-fiche-produit.jpg) |

| Panier | Commande | Boutique restaurée dans Docker |
| --- | --- | --- |
| ![Panier](captures/04-panier.jpg) | ![Commande](captures/05-commande.jpg) | ![Docker](captures/08-docker-localhost-8080.jpg) |

Autres captures : [boutique](captures/02c-boutique.jpg), [fiche produit sur téléphone](captures/02b-fiche-telephone.jpg), [confirmation de commande](captures/06-confirmation.jpg), [e-mail de confirmation dans Mailpit](captures/07-email-confirmation.jpg).

## Contenu du dépôt

```
README.md            ce fichier
NOTE.md              partie 1 : note de cadrage
charte/              charte et logo
theme/               thème exporté (Éditeur > Outils > Exporter)
api/                 collection Postman
captures/            captures d'écran
docker-compose.yml   MariaDB + WordPress + WP-CLI
scripts/             sauvegarde.sh et restauration.sh
sauvegardes/         sauvegarde de démonstration (données fictives, vérifiée)
.env.example         noms des variables, sans valeurs
```

Le cœur de WordPress, les extensions et `.env` ne sont pas dans Git : ils se réinstallent ou restent sur ta machine.

## Relancer la boutique depuis un clone (Docker)

**Prérequis** : Git, Docker Desktop démarré, un terminal Bash (sous Windows : **Git Bash**), le port 8080 libre.

```bash
git clone https://github.com/camesto/repaire-des-des.git
cd repaire-des-des
cp .env.example .env
# Ouvre .env et remplis DB_PASSWORD, DB_ROOT_PASSWORD et WP_ADMIN_PASSWORD
bash scripts/restauration.sh
```

**Résultat attendu** : le script finit par `Boutique restaurée : http://localhost:8080`. Ouvre cette adresse : tu vois l'accueil vert et crème, 14 jeux avec leurs photos et le panier. L'administration est sur `http://localhost:8080/wp-admin`, avec l'utilisateur `admin` et le `WP_ADMIN_PASSWORD` de ton `.env`.

Temps mesuré le 4 décembre 2026 : 79 s à partir de volumes vides, quand les images Docker sont déjà téléchargées. Le premier lancement télécharge en plus les images MariaDB et WordPress.

Ce que fait `scripts/restauration.sh`, dans l'ordre :

1. `docker compose up -d --wait db wordpress` : démarre MariaDB et WordPress.
2. `wp db import` : importe `sauvegardes/base-demo-2026-12-04.sql`.
3. `wp search-replace 'http://le-repaire-des-ds.local' 'http://localhost:8080' --all-tables` : change l'adresse. On ne modifie jamais l'URL dans le fichier SQL, car les données sérialisées casseraient.
4. Décompresse les médias dans `wp-content/uploads` et copie `theme/` dans `wp-content/themes/twentytwentyfive`.
5. Installe et active WooCommerce et WooCommerce Stripe Gateway, puis les traductions françaises.
6. Donne au compte `admin` le mot de passe de `.env`. La sauvegarde du dépôt ne contient aucun mot de passe.
7. Vide les caches.

Pour une autre sauvegarde : `bash scripts/restauration.sh base-AAAA-MM-JJ.sql medias-AAAA-MM-JJ.tar.gz` (fichiers placés dans `sauvegardes/`).
Pour arrêter : `docker compose down`. Pour tout effacer et recommencer : `docker compose down -v`.
Les e-mails ne partent pas dans Docker : il n'y a pas de Mailpit dans cette pile.

