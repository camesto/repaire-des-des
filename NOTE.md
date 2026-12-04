# Note de cadrage · Le Repaire des Dés

Boutique fictive de jeux de société à Rennes, sur WordPress 7.1.5 et WooCommerce 11.3.1.

## 1. Ce que le CMS fait à notre place

Notre projet précédent ([camesto/boutique-front](https://github.com/camesto/boutique-front)) reliait un front React à un back Strapi, et on avait tout codé à la main.

| Besoin | Avant (Strapi + React) | Maintenant (WooCommerce) |
| --- | --- | --- |
| Catalogue | 3 types de contenu, pas de variations. | Produits variables, attributs, galeries, promos datées. |
| Panier | Dans le `localStorage` du navigateur (`App.jsx` l. 10-14). | Côté serveur, avec un `Cart-Token`. |
| Commande | Total calculé par le navigateur (`App.jsx` l. 136-152), stock jamais baissé. | Total recalculé par le serveur, stock et e-mails gérés. |
| Statuts | 2 : `en-attente` et `validee` (`commande/schema.json`). | 8 statuts, avec un historique. |
| TVA, livraison, promo, paiement | Rien. | De simples réglages. |

Deux limites quand même. L'installation de WooCommerce a activé 10 extensions dont on n'avait pas besoin (Jetpack, Klaviyo, Pinterest…), qu'il a fallu désactiver. Et un besoin propre à la boutique, comme un conseiller « nombre de joueurs, âge, durée », demanderait une extension ou du code.

## 2. Le modèle de données

```mermaid
flowchart LR
    Cat[Catégorie] --> Prod[Produit]
    Attr[Attribut] --> Prod
    Prod --> Var[Variation]
    Client --> Panier
    Panier --> Prod
    Promo[Code promo] --> Panier
    Panier --> Cmd[Commande]
    Cmd --> Ligne[Lignes : produit, livraison, taxe, remise]
    Pay[Paiement] --> Cmd
```

| Objet | Tables |
| --- | --- |
| Produit, variation, code promo | `wp_posts` et `wp_postmeta` (prix, stock, UGS) |
| Catégorie, attribut | `wp_terms`, `wp_term_taxonomy`, `wp_woocommerce_attribute_taxonomies` |
| Client | `wp_users` pour un compte, sinon l'adresse est copiée dans la commande |
| Panier | `wp_woocommerce_sessions` |
| Commande | `wp_wc_orders`, `wp_wc_order_addresses` (HPOS, vérifié sur notre site) |
| Lignes de commande | `wp_woocommerce_order_items` et `wp_woocommerce_order_itemmeta` |
| Taxe, livraison, paiement | `wp_woocommerce_tax_rates`, `wp_woocommerce_shipping_zones`, réglages dans `wp_options` |

## 3. Le cycle de vie d'une commande

On a passé des commandes par Postman et dans le navigateur, par virement et par carte de test, puis changé les statuts depuis l'admin.

| Statut | Déclenché par | Stock | Ce qu'on a vu |
| --- | --- | --- | --- |
| En attente de paiement | Le client, avant la réponse de Stripe | Réservé 60 min | Commandes 141 et 142, bloquées là tant que le webhook Stripe ne passait pas. |
| En attente | Le client qui paie par virement | Baisse | Échiquier 6 → 5 → 4. |
| En cours | Stripe (paiement accepté) ou le marchand (virement reçu) | Baisse s'il ne l'a pas déjà fait | Commande 143 par carte : poker 3 → 2. |
| Terminée | Le marchand, à l'expédition | Rien | Commande 132 : e-mail « Ta commande est partie ». |
| Échouée | Stripe (carte refusée) | Jamais baissé | Commande 144 avec la carte `4000 0000 0000 0002`. |
| Annulée | Le marchand, ou WooCommerce si impayée | Remis | Commande 131 : échiquier 4 → 5. |
| Remboursée | Le marchand | Remis si on coche la case | Commande 130 : cartes 38 → 39. |

Il existe aussi un brouillon, créé quand le client ouvre la page Commande ; on n'en a pas gardé en base.

## 4. Notre choix : WooCommerce

1. **Délai** : en une journée de travail, on a mis en place 14 produits, un produit variable, la TVA, 3 livraisons, un code promo et les pages légales. Notre ancien back n'avait aucune de ces règles.
2. **Coût** : deux extensions gratuites suffisent, WooCommerce et Stripe. Le paiement par carte n'est pas à coder ; seuls les frais Stripe par transaction s'appliqueraient. L'ancien projet avait 21 paquets npm à maintenir.
3. **Maintenance** : le gérant change un prix ou un stock depuis l'admin, sans redéployer. Et la boutique se reconstruit depuis le dépôt en 1 à 2 minutes avec Docker.

Du sur-mesure aurait du sens pour un parcours très particulier, comme le conseiller de jeux, ou pour un très gros volume de ventes.
