# Optimisation des coûts AWS : redimensionner un serveur web

🇬🇧 [English version](README.md)

## Le problème
Le site web d'un café tourne sur AWS. Sa base de données a déjà été migrée vers **Amazon RDS**, mais le serveur web est encore une instance `t3.small` sur laquelle l'ancienne base MariaDB locale est toujours installée : un logiciel que personne n'utilise, sur un serveur dimensionné pour une charge qu'il ne porte plus. Dans ce lab (AWS re/Start, lab 189), je devais **réduire les coûts sans casser le site**, et prouver les économies avec le **calculateur de prix AWS**.

## Résultat

| | Avant | Après | Écart |
|---|---|---|---|
| Amazon EC2 (serveur web) | 19,18 USD | 9,59 USD | **−50 %** |
| Amazon RDS for MariaDB | 54,86 USD | 54,86 USD | — |
| **Total par mois** | **74,04 USD** | **64,45 USD** | **−9,59 USD (−13 %)** |
| Total sur 12 mois | 888,48 USD | 773,40 USD | **−115,08 USD** |

![Avant et après](diagram.fr.png)

## Ce que j'ai fait
1. **Retirer la base de données locale inutilisée** (MariaDB) du serveur web
2. **Redimensionner l'instance** de `t3.small` à `t3.micro` avec l'AWS CLI
3. **Vérifier que le site fonctionne toujours** après le changement
4. **Estimer les coûts** avant et après avec le calculateur de prix AWS

J'ai regroupé les commandes CLI dans un script réutilisable : [`rightsize-instance.sh`](scripts/rightsize-instance.sh).

## Étape par étape

### 1. Retirer ce qui ne sert plus
L'application utilise maintenant RDS : le serveur MariaDB local et ses 6 paquets dépendants étaient un poids mort. Je les ai désinstallés :

![MariaDB retirée](captures/02-mariadb-removed.png)

### 2. Redimensionner l'instance
On ne peut changer le type d'une instance que lorsqu'elle est arrêtée. Je l'ai donc arrêtée :

![Arrêt de l'instance](captures/01-stop-instance.png)

Puis j'ai changé son type en `t3.micro`, je l'ai redémarrée et j'ai vérifié le nouveau type :

![Passage en t3.micro](captures/03-resize-to-t3-micro.png)

### 3. Vérifier que rien n'est cassé
Le site du café se charge toujours normalement après le changement :

![Le site fonctionne toujours](captures/04-cafe-site-still-works.png)

### 4. Prouver les économies
J'ai estimé le coût mensuel de l'architecture avec le calculateur de prix AWS, avant (`t3.small`)…

![Coût avant](captures/05-cost-before.png)

…et après (`t3.micro`) :

![Coût après](captures/06-cost-after.png)

## Difficultés et ce que j'en retiens
- **Ma première estimation était fausse** (76,34 USD) : j'avais saisi 40 Go de stockage RDS au lieu de 20 Go. Une estimation de coûts ne vaut que par ses données d'entrée : j'ai donc vérifié chaque ligne avec la vraie configuration avant d'utiliser les chiffres.
- **L'adresse IP publique change** après un arrêt et un redémarrage. Tout ce qui pointait vers l'ancienne adresse (un favori, un enregistrement DNS) ne fonctionne plus. En production, une **adresse IP Elastic** ou un équilibreur de charge évite ce problème.
- **On ne peut pas changer le type d'une instance en marche** : le redimensionnement implique une courte interruption, qu'il faut planifier.

## Le risque d'optimiser uniquement pour les coûts
Réduire trop la capacité peut ralentir l'application ou la faire tomber lors d'un pic de trafic. Une panne ou le non-respect d'un engagement de niveau de service peut coûter bien plus cher que les économies réalisées sur la facture. Optimiser, c'est **ajuster la capacité au besoin réel**, après avoir vérifié les exigences de performance, et non simplement choisir la plus petite option.

**Le compromis dans ce lab :** la `t3.micro` divise par deux le coût EC2, mais aussi le processeur et la mémoire. Si le trafic augmentait fortement, cette instance plus petite pourrait devenir un goulot d'étranglement.

## Ce que je ferais en production
- Fonder la décision sur des **métriques CloudWatch** (processeur, mémoire, réseau) sur plusieurs semaines, et non sur une seule observation
- Utiliser **AWS Compute Optimizer** pour obtenir des recommandations de redimensionnement
- Regarder la plus grosse ligne de coût : **RDS représente 85 % de la facture**. Les étapes suivantes seraient de vérifier son utilisation et d'envisager une **instance réservée** ou un **Savings Plan**
- Placer les serveurs web dans un **groupe Auto Scaling** pour que la capacité suive le trafic
- Créer une alerte **AWS Budgets** pour détecter toute dérive des coûts

---
*Projet réalisé dans le cadre du programme AWS re/Start. L'énoncé du lab appartient à AWS ; ce dépôt contient mon propre travail et mes résultats.*
