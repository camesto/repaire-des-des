\# Tests du binôme



Date : 05/12/2026

Temps (ligne real) : 4m52.339s

Dernière ligne affichée : Boutique restaurée : http://localhost:8080 (compte : admin) · e-mails : http://localhost:8025

La boutique s'ouvre sur http//localhost:8080 : oui

Problème rencontré : aucun



\# 3. Visite côté client

\- Nombre de jeux dans la boutique : 14

\- La mallette de poker est en promo : oui

\- Le backgammon est en rupture de stock : oui

\- Sur le set de dés, on peut choisir la couleur et la matière : oui

\- Une chose que j'ai trouvée bien : Choix de la couleur et la matière

\- Une chose à améliorer : Ajout de la langue Anglaise



\# 4. Commande par virement

\- Numéro de commande : 139

\- Statut affiché : Commande reçue

\- E-mails reçus dans Mailpit : \[Le Repaire des Dés] : Vous avez une nouvelle commande n°139; Ta commande n°139 est bien reçue

\- Si je ne coche pas les CGV, que se passe-t-il ? Impossible de valider la commande



\## 5. Traitement dans l'admin

\- Passage à « En cours » : e-mail reçu = On prépare ton colis !

\- Passage à « Terminée » : e-mail reçu = Tes jeux sont en route !

\- Remarque : Pour chaque changement de statut, un email est envoyé



\## 6. Annulation et stock- Jeu choisi : Échiquier en bois « Tour de Rennes »  

\- Stock avant : 4 / après la commande : 3 / après l'annulation : 4

\- Numéro de la commande annulée : 140



\## 7. Code promo et livraison offerte

\- Total du panier avant le code : 42,00

\- Réduction avec TABLEE10 : 38,49

\- Bandeau sous 50 € : Plus que 18,42 € pour la livraison offerte

\- Bandeau au-dessus de 50 € : Plus que 5,00 € pour la livraison offerte

\- Livraison gratuite proposée au-dessus de 50 € : non



\## 8. API avec Postman

\-Tests réussis : 11 sur 11

\- Statut de la requête « commandes sans clé » : 401 (normalement 401 : c'est voulu)

\- Problème : aucun

