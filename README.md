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

Autres captures : [boutique](captures/02c-boutique.jpg), [fiche produit sur téléphone](captures/02b-fiche-telephone.jpg), [confirmation de commande](captures/06-confirmation.jpg), [e-mail de confirmation dans Mailpit](captures/07-email-confirmation.jpg), [paiement par carte de test Stripe](captures/10-paiement-carte-stripe.jpg).

## Contenu du dépôt

```
README.md            ce fichier
NOTE.md              partie 1 : note de cadrage
charte/              charte et logo
theme/               thème exporté (Éditeur > Outils > Exporter)
extension/           extension maison « livraison offerte » (bonus)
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
5. Installe et active WooCommerce et WooCommerce Stripe Gateway, copie et active notre extension `extension/repaire-livraison-offerte`, puis installe les traductions françaises.
6. Donne au compte `admin` le mot de passe de `.env`. La sauvegarde du dépôt ne contient aucun mot de passe.
7. Vide les caches.

Pour une autre sauvegarde : `bash scripts/restauration.sh base-AAAA-MM-JJ.sql medias-AAAA-MM-JJ.tar.gz` (fichiers placés dans `sauvegardes/`).
Pour arrêter : `docker compose down`. Pour tout effacer et recommencer : `docker compose down -v`.
Les e-mails ne partent pas dans Docker : il n'y a pas de Mailpit dans cette pile.

## Ce qui est configuré

- **Catalogue** : 14 jeux publiés dans 3 catégories (Jeux de plateau 5, Jeux de cartes 4, Dés et petits jeux 5). Chaque jeu a une photo carrée de 1200 × 1200 px avec un texte alternatif, une description courte et une longue, une UGS (`RDD-…`) et la gestion du stock.
  - 5 galeries : échiquier, jeu du moulin, mahjong, tarot, mallette de poker.
  - Produit variable : *Set de 7 dés polyédriques*, 2 attributs (Couleur, Matière), 4 variations avec prix et stock (12,90 € ou 29,90 €).
  - Promotion datée : *Mallette de poker*, 49,90 € → 39,90 € du 1er au 31 décembre 2026.
  - Rupture volontaire : *Backgammon « Tric-trac breton »*, stock 0.
- **TVA** : prix saisis TTC, taux unique de 20 % pour la France. Pas de taux réduit : les jeux de société sont au taux normal.
- **Livraison**, zone France : livraison offerte dès 50 € (proposée en premier), Colissimo 6,90 € TTC, point relais 4,90 € TTC. WooCommerce saisit les frais hors taxes : 5,75 € et 4,083333 € HT.
- **Paiement** : virement bancaire (RIB fictif) actif. Carte via Stripe en **mode test** : clés saisies dans l'administration, jamais dans Git ni dans la sauvegarde de démonstration. Option « paiement optimisé » désactivée : elle confirme le paiement par un webhook, que Stripe ne peut pas joindre sur un site `.local`.
- **Code promo** `TABLEE10` : −10 %, minimum 30 € d'achat, hors promotions, jusqu'au 31 janvier 2027. Testé : refusé à 6,90 €, accepté à 55,90 € (total 50,31 €).
- **Pages légales** : Mentions légales, CGV, Politique de confidentialité, liées dans le pied de page. La case « J'ai lu et j'accepte les CGV… » est obligatoire au paiement : testé, la commande est bloquée tant qu'elle n'est pas cochée.
- **Commande de test** dans le navigateur, de la fiche produit à l'e-mail : commandes 131, 132, 135 et 137, e-mails reçus dans Mailpit. Statuts et stock observés : voir NOTE.md, partie 3.

## Design

- Palette et polices de la charte réglées dans **Styles**. Les 3 couleurs de la charte remplacent la palette du thème, avec 5 nuances dérivées pour les fonds et les bordures. Titres en Bricolage Grotesque, texte en Source Sans 3.
- **En-tête** (élément de modèle) : bandeau de réassurance, bloc *Logo du site*, slogan, menu, lien vers le compte, mini-panier. L'icône du site reprend la porte du logo.
- **Pied de page** (élément de modèle) : logo, titre, slogan, liens boutique, liens légaux, adresse.
- **Accueil en blocs** : bannière avec bouton vers la boutique, réassurance (les vrais tarifs de livraison), 4 coups de cœur, 3 rayons.
- **Modèle Boutique** : phrase d'accueil et 3 boutons vers les rayons, ajoutés sous le titre. Sur téléphone, il n'y a pas de filtres latéraux : ces boutons évitent de passer par le menu. 12 produits par page.
- **Modèle Fiche produit** : encadré « Livraison offerte dès 50 € · paiement · 14 jours » sous le bouton d'ajout. Il répond aux questions au moment de décider. Libellé « Rayon : » et suppression des étiquettes et marques vides.
- **Page Commande** : l'en-tête simplifié de WooCommerce affiche le logo au lieu du titre en texte.
- **E-mails** : logo en tête, couleurs de la charte, objets et titres tutoyés (« Merci pour ta commande ! »).
- **390 px** : accueil et fiche produit vérifiés en émulation mobile (Chrome), sans défilement horizontal.
- **Export** : fait le 4 décembre 2026 avec la fonction du cœur utilisée par *Éditeur > Outils > Exporter*. Nous avons ensuite copié les fichiers des polices dans `theme/assets/fonts/` et remplacé leurs adresses locales par `file:./assets/fonts/…`, pour que le thème fonctionne sur une autre adresse.

## API et Postman

Import : Postman > *Import* > `api/boutique.postman_collection.json`, puis *Run collection*. Variables : `baseUrl` (par défaut `http://le-repaire-des-ds.local`, ou `http://localhost:8080` pour Docker) et `productId` (89 : jeu de 54 cartes, en stock). `cartToken` et `orderId` sont remplis par les tests. Les requêtes se lancent dans l'ordre.

En ligne de commande : `npx newman run api/boutique.postman_collection.json` (ajoute `--env-var baseUrl=http://localhost:8080` pour Docker). Résultat le 4 décembre 2026 : 11 tests sur 11 réussis sur Local et sur Docker.

| Requête | Statut observé | En-têtes envoyés et reçus |
| --- | --- | --- |
| `GET /wp-json/wc/store/v1/products` | 200 | On envoie seulement `Accept: application/json` ; on reçoit `X-WP-Total: 14` et `X-WP-TotalPages`, et les prix arrivent en centimes (`"price": "690"`, `currency_minor_unit: 2`). |
| `GET /wp-json/wc/store/v1/cart` | 200 | Aucun en-tête particulier envoyé ; la réponse crée le panier et renvoie `Cart-Token` (un jeton JWT, mémorisé dans `cartToken`) avec `Nonce` et `Cart-Hash`. |
| `POST /wp-json/wc/store/v1/cart/add-item` | 201 | On envoie `Cart-Token` et `Content-Type: application/json` ; la réponse renvoie le même `Cart-Token` et un `Cart-Hash` mis à jour. |
| `POST /wp-json/wc/store/v1/checkout` | 200 | On envoie `Cart-Token` et les adresses fictives ; on reçoit `order_id` et `status: on-hold`. La commande apparaît dans *WooCommerce > Commandes* (et dans la table `wp_wc_orders`). |
| `GET /wp-json/wc/v3/orders` sans clé | 401 | Aucun en-tête `Authorization` envoyé ; on reçoit `woocommerce_rest_cannot_view` et aucune donnée. |

**Pourquoi le 401 est une bonne nouvelle.** L'API v3 donne les commandes complètes : noms, adresses, e-mails, téléphones, montants. Sans clé d'API (`ck_…` / `cs_…`) ni compte autorisé, WooCommerce refuse. Personne ne peut aspirer les données clients avec une simple requête.

**Écarts avec le sujet, observés le 4 décembre 2026 sur Local et sur Docker :**

- Le sujet dit que le jeton est « renvoyé dans l'en-tête de la requête ». En pratique, on **envoie** `Cart-Token` dans la requête et le serveur le **renvoie** dans les en-têtes de la réponse. Nos tests vérifient les deux.
- `checkout` répond **200** (pas 201) et la commande est en `on-hold`, car le moyen choisi est le virement.
- Postman et Newman gardent les cookies de session. Nous avons refait `add-item` puis `checkout` avec curl, sans cookie et avec le seul `Cart-Token` : 201 puis 200 (commande 139 sur Docker).
- La Store API **n'exige pas la case CGV** : la case est contrôlée par le bloc Commande dans le navigateur, pas par l'API. En production, il faudrait l'imposer côté serveur.

## Sauvegarde

`scripts/sauvegarde.sh` fait les deux commandes du sujet :

```bash
wp db export base-AAAA-MM-JJ.sql                              # produits, commandes, réglages, pages
tar -czf medias-AAAA-MM-JJ.tar.gz -C wp-content uploads       # images, logo, polices (sans les journaux)
```

**Sur Local** (testé le 4 décembre 2026 depuis Git Bash, avec le WP-CLI de Local dans le `PATH`) : clic droit sur le site > *Open site shell*, puis depuis le dossier `app/public` :

```bash
bash /chemin/vers/repaire-des-des/scripts/sauvegarde.sh
```

Les fichiers vont dans `app/sauvegardes/`, **à côté** du dossier public. Dans `app/public/`, ils seraient téléchargeables par n'importe qui. Résultat mesuré : base 867 Ko, médias 14 Mo.

**Chaque nuit sur un serveur** (cron de l'utilisateur du site, à 2 h 30) :

```cron
30 2 * * * cd /var/www/repaire/public && GARDER_JOURS=14 bash /opt/repaire/scripts/sauvegarde.sh /mnt/sauvegardes/repaire >> /var/log/sauvegarde-repaire.log 2>&1
```

`/mnt/sauvegardes` est **un autre disque** que celui du site. Si le disque du site meurt, les sauvegardes restent. `GARDER_JOURS=14` supprime les sauvegardes de plus de 14 jours. Pour résister aussi à la perte du serveur, on ajoute une copie hors site, par exemple avec `rclone copy /mnt/sauvegardes/repaire distant:repaire` (stockage objet ou NAS).

**La sauvegarde de démonstration** (`sauvegardes/*-demo-2026-12-04.*`) vient du site Local. La base a été nettoyée dans une **copie** de la base, jamais sur le site :

- mot de passe de l'admin remplacé par une valeur inutilisable ;
- sessions, jetons Jetpack et WooPayments, historique UpdraftPlus et transients supprimés ;
- chemin local du PC retiré.

Contrôles faits avant l'ajout à Git : aucun hash de mot de passe, aucune clé `ck_`/`cs_`/`sk_`/`pk_`, aucun jeton. Les commandes qu'elle contient sont des commandes de test avec des clients fictifs.

### Extension de sauvegarde (UpdraftPlus)

UpdraftPlus est installé sur le site Local. Une sauvegarde complète a été lancée le 4 décembre 2026. Durée : 6 min 52 s, pour 5 archives (base 156 Ko, extensions 81 Mo, thèmes 13 Mo, médias 14 Mo, autres 3 Mo) dans `wp-content/updraft/`.

- **En plus de notre script** : planification depuis l'administration, envoi vers un stockage distant (Google Drive, S3, FTP…), restauration en un clic, sauvegarde des extensions et des thèmes.
- **En moins** : elle a besoin d'un WordPress qui démarre. Si la base ou PHP est cassé, on ne peut plus ouvrir l'écran de restauration. Par défaut, elle range aussi les archives dans `wp-content`, donc sur le même disque que le site. Notre script et Docker ne dépendent que de la ligne de commande.

### Restaurer chez un hébergeur mutualisé (cPanel)

Dans cPanel, on crée une base MySQL et son utilisateur (*Bases de données MySQL*). On importe `base-….sql` avec **phpMyAdmin**. On envoie WordPress, `theme/` et le contenu de `medias-….tar.gz` dans `public_html/wp-content/` avec le **gestionnaire de fichiers** (qui sait décompresser une archive) ou en **SFTP**. On renseigne le nom de la base, l'utilisateur, le mot de passe et `DB_HOST` dans **`wp-config.php`**. On change l'URL avec `wp search-replace` si l'hébergeur fournit un terminal SSH ; sinon avec une extension comme Better Search Replace, jamais en modifiant le SQL à la main. On active enfin le **certificat HTTPS** gratuit (AutoSSL / Let's Encrypt), puis on passe l'adresse en `https://`.

**Quand choisir quoi** : cPanel pour un petit commerçant qui veut un hébergement simple et peu cher, sans administrer de serveur. Docker pour développer, tester une restauration ou déployer sur un serveur qu'on gère : la même commande rebâtit le même environnement partout.

## Sécurité

| Mesure | Risque couvert | État |
| --- | --- | --- |
| Aucun secret dans Git : `.env` ignoré, mot de passe admin fixé à la restauration, sauvegarde de démo nettoyée et contrôlée. | Fuite de mots de passe ou de clés par le dépôt public. | **Appliquée** |
| API des commandes protégée (401 sans clé). Clés d'API en lecture seule, une par usage, si on en crée un jour. | Lecture des données personnelles des clients. | **Appliquée** (vérifiée) |
| 10 extensions inutiles désactivées. Seulement 2 réinstallées depuis wordpress.org, plus notre extension maison, à la restauration. | Failles dans du code qui ne sert à rien. | **Appliquée** (suppression définitive prévue) |
| Compte administrateur renommé (pas `admin`), double authentification, utilisateurs masqués dans `/wp-json/wp/v2/users`. Aujourd'hui, cette route affiche bien `admin`. | Attaque par force brute sur un identifiant connu. | **Prévue** |
| HTTPS, limitation des tentatives de connexion, mises à jour automatiques de sécurité, sauvegarde quotidienne hors du disque. | Interception des données, piratage par une faille connue, perte du serveur. | **Prévue** pour la production |

## Sources des images

Toutes les photos viennent d'**Unsplash**, sous la [licence Unsplash](https://unsplash.com/license). Nous les avons recadrées en carré 1200 × 1200 px. Aucune image ne vient du site d'une marque. Nous avons écarté les photos où apparaissaient des logos ou des boîtes de jeux du commerce.

| Fichier | Photographe | Lien |
| --- | --- | --- |
| echiquier-tour-de-rennes | Phillip Flores | <https://unsplash.com/photos/B8IkOhoh128> |
| echiquier-tour-de-rennes-pieces (aussi bannière d'accueil) | Randy Fath | <https://unsplash.com/photos/rLH8fiStSAo> |
| echiquier-tour-de-rennes-cavaliers | Lou Levit | <https://unsplash.com/photos/B4op5oZ4x5Q> |
| echiquier-tour-de-rennes-ombres | Long Chung | <https://unsplash.com/photos/y31WGSQ-ywU> |
| backgammon-tric-trac-breton | Jarl Schmidt | <https://unsplash.com/photos/cNsqotbeHAo> |
| jeu-de-go-pierres-de-l-ille | Elena Popova | <https://unsplash.com/photos/xdXxY5C9PUo> |
| jeu-du-moulin-remparts | Bernd Dittrich | <https://unsplash.com/photos/_AphhRk0RMY> |
| jeu-du-moulin-remparts-partie | Bernd Dittrich | <https://unsplash.com/photos/HMBugh3HZ0M> |
| mahjong-jardin-de-jade | Sunira Moses | <https://unsplash.com/photos/evGd5T76g80> |
| mahjong-jardin-de-jade-tuiles | Jericka Cruz | <https://unsplash.com/photos/t6AUazr8Vzc> |
| cartes-le-valet-vert | Tom M | <https://unsplash.com/photos/UWh8vs4ZMMM> |
| tarot-illustre-78-cartes | Viva Luna Studios | <https://unsplash.com/photos/y3qrbAgm7q8> |
| tarot-illustre-78-cartes-tirage | Camila Vélez | <https://unsplash.com/photos/Ht8bCQ1CjDA> |
| mallette-poker-300-jetons | Amanda Jones | <https://unsplash.com/photos/K2PAVcngNvY> |
| mallette-poker-300-jetons-table | Michał Parzuchowski | <https://unsplash.com/photos/U8n_O7rEq7o> |
| mallette-poker-300-jetons-partie | David Trinks | <https://unsplash.com/photos/VKtjnYXhzGA> |
| coffret-soiree-cartes-et-des | Eyestetix Studio | <https://unsplash.com/photos/UxqoF0LfHB8> |
| set-7-des-polyedriques | Carlos Felipe Ramírez Mesa | <https://unsplash.com/photos/-kwHrztmKzg> |
| des-rouges-de-comptoir | Tim Foster | <https://unsplash.com/photos/y6uilkrSyMs> |
| de-de-poche-noir | Joel Abraham | <https://unsplash.com/photos/8RRYJg26Wr4> |
| dominos-double-six | Ryan Quintal | <https://unsplash.com/photos/Ecp0vf3f_aw> |
| dominos-double-six-partie | Tatiana Rodriguez | <https://unsplash.com/photos/JXr51Nc5lBU> |
| pions-meeples-de-rechange | Jaciel Melnik | <https://unsplash.com/photos/DT9d0RzDfe4> |

## Bonus : extension maison « livraison offerte »

`extension/repaire-livraison-offerte/repaire-livraison-offerte.php` (49 lignes). Au-dessus du panier et de la commande, un bandeau indique « Plus que 22,40 € pour la livraison offerte 🎲 », puis « Bonne nouvelle : ta livraison est offerte ! 🎉 » une fois le seuil atteint ([capture](captures/11-bonus-livraison-offerte.jpg)).

- Le seuil n'est pas écrit en dur : l'extension lit le montant minimum du mode « Livraison gratuite » (50 €). Si le gérant le change, le bandeau suit.
- Le montant se met à jour sans recharger la page : le script lit le panier de la Store API (`wc/store/cart`) à chaque changement.
- Le calcul retire les remises, comme WooCommerce. Testé le 4 décembre 2026 sur Local : 1 article à 6,90 € → « Plus que 43,10 € » ; 8 articles (55,20 €) → offerte, et WooCommerce propose bien la livraison gratuite ; avec `TABLEE10` → « Plus que 0,32 € », et WooCommerce ne la propose plus ; panier vide → bandeau caché.

Installation sur Local : copier le dossier dans `wp-content/plugins/`, puis *Extensions > Activer*. Dans Docker, `restauration.sh` le fait.

## Reste à faire

- [x] **Carte bancaire en bac à sable (Chadi)** : fait le 4 décembre 2026 sur le site Local. Carte de test `4242 4242 4242 4242` : commande 143 passée en « En cours », stock baissé, e-mails reçus dans Mailpit ([capture](captures/10-paiement-carte-stripe.jpg)). La copie Docker n'a pas de clés : la carte n'y est pas active.
- [ ] **Restauration sur une autre machine (binôme)** : depuis un clone propre, suivre « Relancer la boutique depuis un clone », puis ajouter sa capture `captures/09-restauration-binome.jpg` et son résultat ci-dessous, avec son compte GitHub.

Résultat de la restauration chez le binôme : *à compléter par le binôme.*
