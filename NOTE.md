# Note de cadrage — Le Repaire des Dés

Le Repaire des Dés est une boutique fictive de jeux de société à Rennes.

## 1. Ce que le CMS fait à notre place

Dans mon précédent projet e-commerce, j’ai relié une interface React à l’API d’un back-end Strapi. Avec WordPress, nous disposons déjà d’une interface d’administration et d’outils pour gérer les pages et les images. WooCommerce ajoute les fonctions de vente.

| Besoin | Avec Strapi et React | Avec WordPress et WooCommerce |
| --- | --- | --- |
| Catalogue | Définir les données des produits côté Strapi, puis les récupérer et les afficher côté React. | Utiliser les fiches produits, catégories, variations et réglages de stock. |
| Panier et commandes | Relier l’interface aux données du panier et prévoir les règles de commande côté serveur. | Configurer le panier, la page de commande, les statuts et les e-mails fournis. |
| Livraison, TVA et promotions | Définir les règles et prévoir leur application au total de la commande. | Paramétrer les zones de livraison, les taux de TVA et les restrictions des codes promo. |

Deux limites comptent pour notre boutique.

1. **Compatibilité.** Les mises à jour de WordPress, de WooCommerce, du thème et du module de paiement demandent des tests.
2. **Besoins spécifiques.** Un outil qui recommande un jeu selon le nombre de joueurs, leur âge et la durée disponible demanderait une extension ou du développement.

## 2. Le modèle de données de la boutique

```mermaid
flowchart TD
    Cat["Catégorie"] -->|regroupe| Prod["Produit"]
    Prod -->|se décline en| Var["Variation"]
    Attr["Attribut"] -->|définit les options| Var
    Client["Client"] -->|remplit| Panier["Panier"]
    Panier -->|contient| Prod
    Panier -->|peut utiliser| Promo["Code promo"]
    Panier -->|sert à créer| Cmd["Commande"]
    Client -->|passe| Cmd
    Cmd -->|contient| Ligne["Ligne de commande"]
    Ligne -->|référence| Prod
    Ligne -->|peut préciser| Var
    Taxe["Taxe"] -->|s’applique à| Ligne
    Cmd -->|utilise| Liv["Mode de livraison"]
    Cmd -->|enregistre| Paiement["Paiement"]
    Cmd -->|conserve| Promo
```

| Objet | Stockage principal |
| --- | --- |
| Produit et variation | `wp_posts` (`product` et `product_variation`) et `wp_postmeta` pour le prix, le stock et les autres données. |
| Catégorie | `wp_terms`, `wp_term_taxonomy` et `wp_term_relationships`, sous la taxonomie `product_cat`. |
| Attribut | Attributs globaux dans `wp_woocommerce_attribute_taxonomies`. Leurs valeurs sont stockées dans les tables de taxonomies. |
| Client | `wp_users` et `wp_usermeta` pour les comptes. Les coordonnées de l’achat sont aussi enregistrées sur la commande, y compris pour un invité. |
| Panier | Session dans `wp_woocommerce_sessions`. |
| Commande | `wp_wc_orders` et ses tables associées avec HPOS. En stockage classique, `wp_posts` et `wp_postmeta`. |
| Ligne de commande | `wp_woocommerce_order_items` et `wp_woocommerce_order_itemmeta`. |
| Taxe | `wp_woocommerce_tax_rates` et `wp_woocommerce_tax_rate_locations` pour les taux et leurs zones d’application. |
| Mode de livraison | `wp_woocommerce_shipping_zones` et `wp_woocommerce_shipping_zone_methods` pour la configuration. Le mode choisi figure sur la commande. |
| Paiement | Réglages du moyen de paiement dans `wp_options`. Moyen utilisé et référence de transaction, si disponible, sur la commande. |
| Code promo | `wp_posts` (`shop_coupon`) et `wp_postmeta` pour ses réglages et restrictions. |

`wp_` est un exemple de préfixe. Le mode de stockage des commandes sera vérifié dans notre installation. [Tables WooCommerce](https://woocommerce.com/document/installed-database-tables/) · [Stockage HPOS](https://developer.woocommerce.com/docs/features/orders/high-performance-order-storage/)

## 3. Le cycle de vie d’une commande

| Statut | Qui déclenche le changement | Effet sur le stock |
| --- | --- | --- |
| Brouillon | WooCommerce peut créer une commande temporaire lorsque le client utilise le paiement par blocs. | Une réservation temporaire peut s’appliquer. |
| En attente de paiement | Le client valide la commande et le paiement reste à confirmer. | Le stock peut être réservé selon le parcours et les réglages. |
| En attente | Le client choisit le virement. Le marchand doit en vérifier la réception. | Le stock est décrémenté. |
| En cours | Le prestataire confirme le paiement par carte ou le marchand confirme le virement. | Le stock est décrémenté s’il ne l’a pas déjà été. |
| Terminée | Le marchand termine le traitement de la commande. | Aucun nouveau mouvement. |
| Échouée | Le prestataire refuse le paiement. | Le stock est rétabli s’il avait déjà été décrémenté. |
| Annulée | Le marchand annule, ou WooCommerce annule une commande éligible restée impayée après le délai prévu. | La réservation est libérée ou le stock décrémenté est rétabli. |
| Remboursée | Le marchand effectue un remboursement total. | Les articles sont remis en stock si le marchand sélectionne cette option. |

Ce tableau décrit le fonctionnement attendu. Nous vérifierons les statuts et le stock avec nos commandes de test. [Statuts de commande WooCommerce](https://woocommerce.com/document/managing-orders/order-statuses/)

## 4. Notre choix pour Le Repaire des Dés

Nous choisissons **WooCommerce** pour trois raisons.

1. **Délai.** Nous pouvons saisir les **12 produits dans 3 catégories** demandés directement dans l’administration. La création d’un premier produit variable avec un prix et un stock par variation permettra de vérifier que le catalogue couvre nos besoins.
2. **Paiement.** Le sujet demande **deux moyens de paiement de test**. WooCommerce fournit le virement et permet d’ajouter la carte via un prestataire en bac à sable. Nous vérifierons les deux parcours avec des commandes de test.
3. **Maintenance.** L’équipe pourra modifier un prix, un stock ou un code promo depuis l’administration, sans modifier l’interface React d’un projet séparé. Nous pourrons vérifier ce point en changeant le stock d’un jeu et en contrôlant l’affichage de sa fiche.