# Note de cadrage · Le Repaire des Dés

Boutique fictive de jeux de société à Rennes. Site Local : WordPress 7.1.5, WooCommerce 11.3.1, thème Twenty Twenty-Five.

## 1. Ce que le CMS fait à notre place

Notre projet précédent ([camesto/boutique-front](https://github.com/camesto/boutique-front)) reliait un front React à un back Strapi. Nous y avons tout construit à la main.

| Besoin | Strapi + React (vérifié dans l'ancien dépôt) | WordPress + WooCommerce (vérifié sur notre site) |
| --- | --- | --- |
| Catalogue | 3 types de contenu seulement : `produit`, `categorie`, `commande`. Pas de variation ni d'attribut. | Produits simples et variables, attributs globaux (`Couleur`, `Matière`), galeries, UGS, promotions datées. |
| Panier | Gardé dans le navigateur (`localStorage`, `frontend/src/App.jsx` l. 10-14). Le prix est converti en centimes à la main (l. 9). | Panier côté serveur, exposé par la Store API avec un `Cart-Token`. Prix déjà en centimes (`currency_minor_unit`). |
| Commande | Le total est calculé par le navigateur puis envoyé (`App.jsx` l. 136-152). Le contrôleur est celui généré par défaut (`createCoreController`). Le stock ne baisse jamais. | Total recalculé par le serveur, stock décrémenté, e-mails envoyés. |
| Statuts | 2 valeurs : `en-attente`, `validee` (`commande/schema.json`). | 8 statuts gérés, avec historique des notes. |
| TVA, livraison, promo, paiement | Absents. | Réglages : TVA 20 %, zone France, code promo, virement, carte via Stripe. |
| Comptes, médias, pages | Authentification codée dans `Auth.jsx`. | Fournis par WordPress. |

**Deux limites du CMS.**

1. **Dépendances.** L'onboarding de WooCommerce avait activé 10 extensions inutiles (Jetpack, Klaviyo, Pinterest…). Chaque extension ajoute des mises à jour à suivre et des risques. Nous les avons désactivées.
2. **Besoins spécifiques.** Un conseiller « nombre de joueurs, âge, durée » demanderait une extension ou du code PHP. WooCommerce ne le propose pas.

## 2. Le modèle de données d'un commerce

```mermaid
flowchart LR
    Cat[Catégorie] -->|classe| Prod[Produit]
    Attr[Attribut] -->|options de| Prod
    Prod -->|se décline en| Var[Variation]
    Client[Client] -->|remplit| Panier[Panier]
    Panier -->|contient| Prod
    Panier -->|contient| Var
    Promo[Code promo] -->|s'applique à| Panier
    Panier -->|devient| Cmd[Commande]
    Client -->|passe| Cmd
    Cmd -->|contient| Ligne[Ligne de commande]
    Ligne -->|vise| Prod
    Ligne -->|ou vise| Var
    Taxe[Taxe] -->|calculée sur| Ligne
    Liv[Mode de livraison] -->|ligne de livraison| Cmd
    Pay[Paiement] -->|moyen et transaction| Cmd
    Promo -->|ligne de remise| Cmd
```

| Objet | Où il est stocké (préfixe `wp_`) |
| --- | --- |
| Produit, variation | `wp_posts` (`product`, `product_variation`) + `wp_postmeta` (prix, stock, UGS) + `wp_wc_product_meta_lookup`. Exemple : variations 110 à 113 du set de dés. |
| Catégorie | `wp_terms`, `wp_term_taxonomy` (`product_cat`), `wp_term_relationships`. |
| Attribut | `wp_woocommerce_attribute_taxonomies` ; valeurs dans les taxonomies `pa_couleur` et `pa_matiere`. |
| Client | Compte : `wp_users`, `wp_usermeta`. Invité : adresses copiées dans `wp_wc_order_addresses`. |
| Panier | `wp_woocommerce_sessions`, une ligne par session ou `Cart-Token`. |
| Commande | **HPOS vérifié** (`woocommerce_custom_orders_table_enabled = yes`) : `wp_wc_orders`, `wp_wc_order_addresses`, `wp_wc_orders_meta`. |
| Ligne de commande | `wp_woocommerce_order_items` + `wp_woocommerce_order_itemmeta`. La commande 130 contient 3 lignes : `line_item`, `shipping`, `tax`. |
| Taxe | `wp_woocommerce_tax_rates` (FR, 20 %) et `wp_woocommerce_tax_rate_locations`. |
| Mode de livraison | `wp_woocommerce_shipping_zones`, `…_zone_locations`, `…_zone_methods` ; réglages dans `wp_options`. |
| Paiement | Réglages dans `wp_options` (`woocommerce_bacs_settings`…). Moyen choisi dans `wp_wc_orders.payment_method`. |
| Code promo | `wp_posts` (`shop_coupon`) + `wp_postmeta` (montant, minimum, date). |

## 3. Le cycle de vie d'une commande

Nos tests : des commandes par Postman et dans le navigateur, par virement et par carte de test Stripe, puis des changements de statut faits comme le marchand.

| Statut | Qui le déclenche | Effet attendu sur le stock | Observé chez nous |
| --- | --- | --- | --- |
| Brouillon (`checkout-draft`) | WooCommerce, quand le client ouvre la page Commande (bloc). | Aucun. | Pas de brouillon restant en base. |
| En attente de paiement | Client, avant la réponse du prestataire. | Réservé 60 min (`hold_stock_minutes`). | Commandes 141 et 142 : note « Maintien du stock de 60 minutes ». Elles sont restées à ce statut car la confirmation de Stripe passait par un webhook, injoignable sur un site `.local`. |
| En attente (`on-hold`) | Client qui choisit le virement. | Décrémenté. | Cartes 40 → 38 après 2 commandes ; échiquier 6 → 5 → 4. |
| En cours (`processing`) | Prestataire (paiement accepté) ou marchand (virement reçu). | Décrémenté s'il ne l'était pas. | Commandes 130 et 132 : stock inchangé. Commande 143 payée par carte : passée seule en cours, mallette de poker 3 → 2. |
| Terminée | Marchand, à l'expédition. | Aucun. | Commande 132 : inchangé, e-mail « Ta commande est partie ». |
| Échouée | Prestataire (paiement refusé). | Remis en stock. | Commande 144, carte refusée `4000 0000 0000 0002` : « En attente de paiement » → « Échouée », e-mail « Commande échouée ». Stock seulement réservé, jamais baissé. |
| Annulée | Marchand, ou WooCommerce si une commande reste impayée. | Remis en stock. | Commande 131 : échiquier 4 → 5. |
| Remboursée | Marchand, remboursement total. | Remis en stock si la case est cochée. | Commande 130 : cartes 38 → 39. |

## 4. Notre arbitrage : WooCommerce

1. **Délai.** Le 4 décembre 2026, en une séance, nous avons publié 14 produits dans 3 catégories, un produit variable à 4 variations, la TVA, 3 modes de livraison, un code promo et les pages légales. Notre ancien back Strapi n'avait que 3 types de contenu et aucune de ces règles.
2. **Coût et dépendances.** La boutique tourne avec 2 extensions gratuites de wordpress.org : WooCommerce et WooCommerce Stripe Gateway. Le paiement par carte n'est pas à coder. Seuls les frais par transaction de Stripe s'appliqueraient en production. L'ancien projet déclarait 14 paquets npm côté back et 7 côté front, à maintenir nous-mêmes.
3. **Maintenance et reprise.** Le gérant change un prix ou un stock dans l'administration, sans redéployer d'application. La boutique se reconstruit depuis le dépôt : restauration Docker mesurée à 79 s, avec 2 extensions de wordpress.org réinstallées automatiquement.

Le sur-mesure resterait pertinent pour un parcours très spécifique, comme le conseiller de jeux, ou pour un très gros volume.
