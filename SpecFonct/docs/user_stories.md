# User Stories : Système anti-fraude

Réécriture métier du brief `brief_metier_gouvernance.md`, sans aucun détail d'implémentation.

## Langage omniprésent (glossaire)

| Terme métier | Définition |
|---|---|
| Paiement | Tentative de règlement d'une commande par un client. |
| Montant du panier | Somme totale, en euros, de la commande soumise au paiement. |
| Seuil de vigilance | Montant de 10 000 € au-delà duquel le risque est évalué. |
| Pays de livraison | Pays vers lequel la commande doit être livrée. |
| Registre des embargos | Liste des pays avec lesquels l'entreprise refuse de commercer (ex. Syldavie, Bordurie). |
| Client VIP | Client bénéficiant d'un statut privilégié accordé par l'entreprise. |
| Refus de transaction | Décision de ne pas accepter un paiement, notifiée au client. |

---

## US-01 : Blocage des paiements à risque

**En tant que** Responsable de la Gouvernance Financière,
**je veux** que les paiements dont le montant dépasse le seuil de vigilance soient refusés lorsque le pays de livraison figure au registre des embargos,
**afin de** protéger l'entreprise contre les transactions frauduleuses.

### Critères d'acceptation

1. **Paiement à risque refusé** : lorsque le montant du panier dépasse 10 000 € et que le pays de livraison figure au registre des embargos, le paiement est refusé et le client est notifié du refus de transaction pour suspicion de fraude.
2. **Gros montant, pays autorisé** : lorsque le montant du panier dépasse 10 000 € et que le pays de livraison ne figure pas au registre des embargos, le paiement est accepté.
3. **Petit montant, pays sous embargo** : lorsque le montant du panier ne dépasse pas 10 000 €, le paiement est accepté sans évaluation du pays de livraison.
4. **Cas limite** : un montant du panier d'exactement 10 000 € ne dépasse pas le seuil de vigilance ; le paiement est accepté.

---

## US-02 : Passe-droit des clients VIP

**En tant que** Responsable de la Gouvernance Financière,
**je veux** que les paiements des clients VIP soient toujours acceptés, quels que soient le montant du panier et le pays de livraison,
**afin de** ne jamais freiner les achats de nos clients les plus fidèles.

### Critères d'acceptation

1. **VIP prioritaire sur le risque** : lorsqu'un client VIP paie un panier de plus de 10 000 € à livrer dans un pays figurant au registre des embargos, le paiement est accepté.
2. **VIP sans risque** : lorsqu'un client VIP paie un panier de 10 000 € ou moins, le paiement est accepté.

---

## Vérification INVEST

| Critère | US-01 | US-02 |
|---|---|---|
| **I**ndépendante | Livrable seule : le blocage fonctionne sans le passe-droit. | S'ajoute au-dessus d'US-01 sans la modifier. |
| **N**égociable | Le seuil et le registre restent discutables avec le métier. | Le périmètre du statut VIP reste discutable. |
| **V**aleur | Réduit les pertes liées à la fraude. | Préserve la relation avec les meilleurs clients. |
| **E**stimable | Une règle claire : montant × pays. | Une règle claire : statut VIP. |
| **S**mall (petite) | Une seule règle métier. | Une seule règle métier. |
| **T**estable | 4 critères vérifiables, dont un cas limite. | 2 critères vérifiables. |

---

## Termes techniques retirés du brief

| Dans le brief (solution technique) | Dans la spécification (besoin métier) |
|---|---|
| `SELECT * FROM blacklist_pays` | le pays de livraison est évalué selon le registre des embargos |
| l'API renvoie une erreur 403 | le paiement est refusé |
| popup rouge `div class="alert-danger"` | le client est notifié du refus de transaction |
| liste noire | registre des embargos |

---

## Questions ouvertes pour le Product Owner

1. **Adresse IP ou pays de livraison ?** Le brief parle de « vérifier l'adresse IP du client ». Nous retenons le pays de livraison, comme demandé par la méthodologie. À confirmer : un client peut commander depuis un pays et faire livrer dans un autre.
2. **« Dépasse » veut-il dire strictement plus de 10 000 € ?** Nous l'avons interprété ainsi (10 000 € pile est accepté).
3. **Montant TTC ou HT ?** Le brief ne le précise pas.
