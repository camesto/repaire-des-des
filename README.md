# Le Repaire des Dés

Boutique fictive de jeux de société à Rennes, faite avec WordPress 7.1.5 et WooCommerce 11.3.1 pour le projet B3.2 (IRIS, M1). Les noms, adresses et coordonnées bancaires sont inventés.

La charte est dans `charte/` et la note de cadrage dans [NOTE.md](NOTE.md).

| Accueil | Téléphone (390 px) | Fiche produit |
| --- | --- | --- |
| ![Accueil](captures/01-accueil.jpg) | ![Vue téléphone](captures/02-vue-telephone.jpg) | ![Fiche produit](captures/03-fiche-produit.jpg) |

| Panier | Commande | Restaurée dans Docker |
| --- | --- | --- |
| ![Panier](captures/04-panier.jpg) | ![Commande](captures/05-commande.jpg) | ![Docker](captures/08-docker-localhost-8080.jpg) |

Autres captures : [boutique](captures/02c-boutique.jpg), [fiche sur téléphone](captures/02b-fiche-telephone.jpg), [confirmation](captures/06-confirmation.jpg), [e-mail](captures/07-email-confirmation.jpg), [paiement par carte](captures/10-paiement-carte-stripe.jpg), [bandeau livraison](captures/11-bonus-livraison-offerte.jpg).

## Relancer la boutique

Il faut Git, Docker Desktop lancé, Git Bash sous Windows et les ports 8080 et 8025 libres.

```bash
git clone https://github.com/camesto/repaire-des-des.git
cd repaire-des-des
cp .env.example .env      # puis remplir les 3 mots de passe (et les clés Stripe de test si on veut la carte)
bash scripts/restauration.sh
```

À la fin, la boutique est sur http://localhost:8080 et l'admin sur `/wp-admin` (compte `admin`, mot de passe `WP_ADMIN_PASSWORD` du `.env`). Chez nous, ça prend 1 à 2 minutes, plus au premier lancement le temps de télécharger les images Docker.

Le script importe `sauvegardes/base-demo-2026-12-04.sql`, change l'adresse avec `wp search-replace` (pas à la main, sinon les données sérialisées cassent), remet les médias et le thème, puis installe WooCommerce, Stripe et notre extension. `docker compose down -v` efface tout pour recommencer. Les e-mails de la boutique arrivent dans Mailpit, sur http://localhost:8025.

Pour payer par carte, il faut mettre ses clés Stripe de test (`pk_test_…` et `sk_test_…`) dans `.env` : le script active alors la carte. Elles restent dans `.env`, jamais dans Git. Sans clés, seul le virement est proposé. On l'a testé depuis un clone propre : commande payée avec `4242 4242 4242 4242`, passée « En cours », e-mails reçus dans Mailpit.

## La boutique

- **Catalogue** : 14 jeux en 3 catégories, une photo par jeu, des galeries sur 5 jeux. Le set de dés est le produit variable (couleur et matière). La mallette de poker est en promo tout le mois de décembre, le backgammon est en rupture.
- **Vente** : prix TTC avec TVA à 20 %. Livraison offerte dès 50 €, sinon Colissimo 6,90 € ou point relais 4,90 €. Paiement par virement ou par carte en mode test Stripe.
- **Code promo** `TABLEE10` : −10 % dès 30 € d'achat, jusqu'au 31 janvier 2027.
- **Légal** : mentions légales, CGV et politique de confidentialité dans le pied de page. La case CGV est obligatoire pour commander.
- **Design** : couleurs et polices de la charte dans les Styles, logo dans l'en-tête et le pied de page, accueil en blocs. On a retouché les modèles Boutique (boutons vers les rayons) et Fiche produit (encadré livraison, paiement, retours). Les e-mails ont le logo et tutoient le client. Le thème exporté est dans `theme/`.

On a désactivé le « paiement optimisé » de Stripe : il confirme le paiement par un webhook, et Stripe ne peut pas joindre un site qui tourne sur notre PC (`.local` ou `localhost`). Dans la copie Docker, le script ne garde que la carte et le virement : pas de Klarna, d'Amazon Pay ni de boutons de paiement express. Link reste dans le formulaire de carte, car Stripe ne l'affiche pas sans lui.

## Postman

Importer `api/boutique.postman_collection.json` et lancer la collection. Par défaut elle vise le site Local ; pour la copie Docker, mettre `baseUrl` à `http://localhost:8080`. Résultat : 11 tests sur 11, sur Local et sur Docker. Les routes ci-dessous sont sous `/wp-json`.

| Requête | Statut | En-têtes |
| --- | --- | --- |
| `GET /wc/store/v1/products` | 200 | `X-WP-Total` donne le nombre de produits. Les prix sont en centimes. |
| `GET /wc/store/v1/cart` | 200 | La réponse crée le panier et renvoie un `Cart-Token`. |
| `POST /wc/store/v1/cart/add-item` | 201 | On renvoie le `Cart-Token` pour retrouver le même panier. |
| `POST /wc/store/v1/checkout` | 200 | Avec le `Cart-Token` et une adresse, on obtient l'`order_id`. |
| `GET /wc/v3/orders` sans clé | 401 | Sans clé d'API, pas d'accès aux commandes. |

Le 401 est voulu : cette route donne les noms, adresses et e-mails des clients. Deux choses vues en testant : le checkout répond 200 et pas 201, et l'API ne vérifie pas la case CGV, seul le formulaire le fait.

## Sauvegarde

`scripts/sauvegarde.sh` fait un `wp db export` de la base et une archive du dossier `uploads`. Sur Local, on le lance depuis *Open site shell* ; les fichiers vont dans `app/sauvegardes/`, hors du dossier public. Chez nous : base 867 Ko, médias 14 Mo.

Sur un serveur, on le lancerait chaque nuit avec cron, vers un autre disque :

```cron
30 2 * * * cd /var/www/repaire/public && GARDER_JOURS=14 bash /opt/repaire/scripts/sauvegarde.sh /mnt/sauvegardes/repaire
```

Ajouter une copie hors du serveur, avec `rclone` par exemple, protège aussi de la perte de la machine. La sauvegarde du dépôt a été nettoyée sur une copie de la base : pas de mot de passe, de jeton, de clé ni de données réelles.

**UpdraftPlus** : on l'a essayé sur Local, avec une sauvegarde complète en 6 min 52 s. Il fait plus que notre script : planification, envoi vers Drive ou S3, restauration en un clic. Mais il a besoin d'un WordPress qui démarre, et par défaut il range tout sur le même disque que le site.

**Chez un hébergeur avec cPanel** : créer la base dans *Bases de données MySQL*, importer le `.sql` avec phpMyAdmin, envoyer les fichiers avec le gestionnaire de fichiers ou en SFTP, puis remplir `wp-config.php`. On change l'adresse avec `wp search-replace` ou une extension, et on active le HTTPS gratuit. cPanel convient à un petit commerçant qui ne veut pas gérer de serveur. Docker sert plutôt à développer et à tester une restauration.

## Sécurité

| Mesure | État |
| --- | --- |
| Pas de secret dans Git : `.env` ignoré, sauvegarde nettoyée, clés Stripe seulement dans l'admin ou dans `.env`. | Faite |
| API des commandes fermée sans clé (401). | Faite |
| 10 extensions inutiles désactivées. | Faite |
| Renommer le compte `admin`, qu'on voit dans `/wp-json/wp/v2/users`, et ajouter la double authentification. | À faire en production |
| HTTPS, limite des essais de connexion, mises à jour automatiques et sauvegarde hors site. | À faire en production |

## Bonus : extension « livraison offerte »

`extension/repaire-livraison-offerte/` (49 lignes) ajoute au-dessus du panier un bandeau « Plus que 22,40 € pour la livraison offerte », qui devient « ta livraison est offerte » au-dessus de 50 €. Le seuil est lu dans les réglages de livraison, et le montant suit le panier sans recharger la page. Sur Local, il suffit de copier le dossier dans `wp-content/plugins/` et de l'activer ; `restauration.sh` le fait pour Docker.

## Images

Photos Unsplash ([licence](https://unsplash.com/license)), recadrées en carré : Phillip Flores, Randy Fath, Lou Levit, Long Chung, Jarl Schmidt, Elena Popova, Bernd Dittrich, Sunira Moses, Jericka Cruz, Tom M, Viva Luna Studios, Camila Vélez, Amanda Jones, Michał Parzuchowski, David Trinks, Eyestetix Studio, Carlos Felipe Ramírez Mesa, Tim Foster, Joel Abraham, Ryan Quintal, Tatiana Rodriguez et Jaciel Melnik. On a évité les photos avec des marques ou des boîtes de jeux du commerce.

## Reste à faire

- [x] Paiement par carte de test (Chadi) : commande 143 payée avec `4242 4242 4242 4242`, e-mails reçus dans Mailpit.
- [ ] Restauration sur une autre machine (binôme) : suivre « Relancer la boutique », ajouter `captures/09-restauration-binome.jpg` et le résultat ci-dessous.

Résultat chez le binôme : *à compléter.*
