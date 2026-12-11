# StockMaster-Pro : architecture comportementale

Ce document décrit le traitement d'une déclaration de mouvement de stock, de la requête du scanner jusqu'à l'écriture en base.
Il s'appuie sur le schéma `01_database_schema.sql` et sur le contrat `03_api_contract.yaml`.

## 1. Dictionnaire de correspondance des noms

Les trois couches désignent les mêmes concepts avec la convention propre à chacune : snake_case en SQL, camelCase en JSON.

| Concept métier | SQL (`01_database_schema.sql`) | API JSON (`03_api_contract.yaml`) | Type |
|---|---|---|---|
| Emplacement | `mouvement_stock.id_emplacement` → `emplacement.id` | `emplacementId` | entier ≥ 1 (`INTEGER` / `int32`) |
| Type de mouvement | `mouvement_stock.type_mouvement` | `typeMouvement` | `'ENTREE'` ou `'SORTIE'` |
| Quantité | `mouvement_stock.quantite` | `quantite` | entier ≥ 1 (`INTEGER` / `int32`) |
| Date du mouvement | `mouvement_stock.date_mouvement` | `dateMouvement` | `TIMESTAMPTZ` / `date-time` |
| Identifiant du mouvement | `mouvement_stock.id` | `id` | entier ≥ 1 (`SERIAL` / `int32`) |
| Stock disponible | vue `stock_emplacement.quantite_disponible` | non exposé | entier (somme des mouvements) |

## 2. Diagramme de séquence : déclarer un mouvement

```mermaid
sequenceDiagram
    autonumber
    actor M as Manutentionnaire
    participant API as API StockMaster-Pro
    participant DB as Base PostgreSQL

    M->>API: POST /inventory/movements<br/>{emplacementId, typeMouvement, quantite}

    alt Payload non conforme au schéma MouvementStockCreation
        API-->>M: 400 Bad Request (PAYLOAD_INVALIDE)
    else Payload conforme
        API->>DB: BEGIN
        API->>DB: SELECT id FROM emplacement<br/>WHERE id = :emplacementId FOR UPDATE
        alt Emplacement introuvable
            DB-->>API: 0 ligne
            API->>DB: ROLLBACK
            API-->>M: 404 Not Found (EMPLACEMENT_INTROUVABLE)
        else Emplacement trouvé (ligne verrouillée)
            DB-->>API: 1 ligne
            API->>DB: SELECT quantite_disponible FROM stock_emplacement<br/>WHERE id_emplacement = :emplacementId
            DB-->>API: quantite_disponible
            alt typeMouvement = SORTIE et quantite > quantite_disponible
                API->>DB: ROLLBACK
                API-->>M: 409 Conflict (STOCK_INSUFFISANT)
            else ENTREE, ou SORTIE couverte par le stock
                API->>DB: INSERT INTO mouvement_stock<br/>(id_emplacement, type_mouvement, quantite)<br/>RETURNING id, date_mouvement
                DB-->>API: id, date_mouvement
                API->>DB: COMMIT
                API-->>M: 201 Created (MouvementStock)
            end
        end
    end
```

## 3. Règles de décision

| Situation | Réponse | Effet en base |
|---|---|---|
| Champ manquant, champ inconnu, type inconnu, quantité ≤ 0 | `400` `PAYLOAD_INVALIDE` | aucune requête |
| Emplacement inexistant | `404` `EMPLACEMENT_INTROUVABLE` | `ROLLBACK` |
| `SORTIE` avec `quantite` > `quantite_disponible` | `409` `STOCK_INSUFFISANT` | `ROLLBACK` |
| `SORTIE` avec `quantite` = `quantite_disponible` | `201` | stock ramené à 0 (autorisé) |
| `ENTREE` | `201` | nouveau mouvement |

## 4. Pourquoi verrouiller l'emplacement (`FOR UPDATE`)

Sans verrou, deux manutentionnaires peuvent vider le même emplacement en même temps :

1. Le stock vaut 70. A demande une sortie de 50, B une sortie de 40.
2. A et B lisent tous les deux 70 : chacun pense que sa sortie est couverte.
3. Les deux mouvements sont enregistrés : le stock tombe à −20.

Le `SELECT … FOR UPDATE` sur la ligne de l'emplacement oblige B à attendre la fin de la transaction de A.
B relit alors 20, et sa sortie de 40 est rejetée en `409`.
Le verrou porte sur `emplacement` car la table `mouvement_stock` n'a pas encore de ligne à verrouiller pour le nouveau mouvement.
