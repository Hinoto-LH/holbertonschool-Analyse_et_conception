-- =============================================================
-- StockMaster-Pro : schéma de la base de données (3NF)
-- SGBD       : PostgreSQL 15+
-- Rôle       : socle physique de l'inventaire par mouvements
--              (Event Sourcing : le stock est la somme des mouvements)
-- Idempotent : peut être relancé autant de fois que nécessaire.
-- =============================================================

BEGIN;

-- -------------------------------------------------------------
-- 1. Nettoyage (ordre inverse des dépendances)
-- -------------------------------------------------------------
DROP VIEW  IF EXISTS stock_emplacement;
DROP TABLE IF EXISTS mouvement_stock CASCADE;
DROP TABLE IF EXISTS emplacement CASCADE;
DROP TABLE IF EXISTS produit CASCADE;
DROP FUNCTION IF EXISTS interdire_modification_mouvement();

-- -------------------------------------------------------------
-- 2. Référentiels
-- -------------------------------------------------------------

-- PRODUIT : article physique identifié par la référence scannée
CREATE TABLE produit (
    id         SERIAL        PRIMARY KEY,
    reference  VARCHAR(50)   NOT NULL
        CONSTRAINT uq_produit_reference UNIQUE,
    libelle    VARCHAR(150)  NOT NULL
);

-- EMPLACEMENT : case de l'entrepôt (ex : allée A, rayon 2)
-- Contient un et un seul type de produit (id_produit NOT NULL).
-- Volontairement SANS colonne de quantité : voir la vue stock_emplacement.
CREATE TABLE emplacement (
    id          SERIAL       PRIMARY KEY,
    allee       VARCHAR(10)  NOT NULL,
    rayon       INTEGER      NOT NULL
        CONSTRAINT chk_emplacement_rayon_positif CHECK (rayon > 0),
    id_produit  INTEGER      NOT NULL,
    CONSTRAINT uq_emplacement_allee_rayon UNIQUE (allee, rayon),
    CONSTRAINT fk_emplacement_produit
        FOREIGN KEY (id_produit) REFERENCES produit (id)
        ON DELETE RESTRICT
);

-- -------------------------------------------------------------
-- 3. Journal des mouvements (immuable, en ajout seul)
-- -------------------------------------------------------------

-- MOUVEMENT_STOCK : chaque entrée ou sortie est un fait historique.
-- La quantité est toujours positive ; le sens est porté par type_mouvement.
CREATE TABLE mouvement_stock (
    id              SERIAL       PRIMARY KEY,
    id_emplacement  INTEGER      NOT NULL,
    type_mouvement  VARCHAR(10)  NOT NULL
        CONSTRAINT chk_mouvement_type CHECK (type_mouvement IN ('ENTREE', 'SORTIE')),
    quantite        INTEGER      NOT NULL
        CONSTRAINT chk_mouvement_quantite_positive CHECK (quantite > 0),
    date_mouvement  TIMESTAMPTZ  NOT NULL DEFAULT now(),
    CONSTRAINT fk_mouvement_emplacement
        FOREIGN KEY (id_emplacement) REFERENCES emplacement (id)
        ON DELETE RESTRICT
);

-- Accélère le calcul du stock d'un emplacement (SUM filtré par emplacement)
CREATE INDEX idx_mouvement_stock_emplacement ON mouvement_stock (id_emplacement);

-- Immutabilité : un mouvement ne se modifie ni ne se supprime.
-- Une erreur se corrige par un mouvement inverse (contre-passation).
CREATE FUNCTION interdire_modification_mouvement() RETURNS trigger AS $$
BEGIN
    RAISE EXCEPTION 'mouvement_stock est immuable : % interdit, enregistrez un mouvement inverse', TG_OP;
END;
$$ LANGUAGE plpgsql;

CREATE TRIGGER trg_mouvement_stock_immuable
    BEFORE UPDATE OR DELETE ON mouvement_stock
    FOR EACH ROW EXECUTE FUNCTION interdire_modification_mouvement();

-- -------------------------------------------------------------
-- 4. Stock actuel = somme des mouvements (jamais stocké)
-- -------------------------------------------------------------
CREATE VIEW stock_emplacement AS
SELECT
    e.id          AS id_emplacement,
    e.allee,
    e.rayon,
    e.id_produit,
    COALESCE(SUM(CASE m.type_mouvement
                     WHEN 'ENTREE' THEN m.quantite
                     WHEN 'SORTIE' THEN -m.quantite
                 END), 0) AS quantite_disponible
FROM emplacement e
LEFT JOIN mouvement_stock m ON m.id_emplacement = e.id
GROUP BY e.id, e.allee, e.rayon, e.id_produit;

COMMIT;
