-- =========================================================
-- GOLD LAYER - STAR SCHEMA
-- =========================================================

-- =========================================================
-- DIM CLIENT
-- =========================================================
CREATE TABLE gold.dim_client (
    id_client INT IDENTITY(1,1) PRIMARY KEY,

    client_code VARCHAR(20) NOT NULL,
    raison_sociale VARCHAR(255) NOT NULL,
    segment VARCHAR(100) NOT NULL,

    contact_nom VARCHAR(255),
    contact_email VARCHAR(255),
    telephone VARCHAR(50),

    statut_compte VARCHAR(50),
    commercial_ref VARCHAR(50),

    score_fidelite DECIMAL(5,2),

    date_creation_compte DATE
);

-- =========================================================
-- DIM REGION
-- =========================================================
CREATE TABLE gold.dim_region (
    id_region INT IDENTITY(1,1) PRIMARY KEY,

    pays VARCHAR(100) NOT NULL,
    region VARCHAR(100) NOT NULL,
    site_rattachement VARCHAR(100),
    ville_rattachement VARCHAR(100)
);

-- =========================================================
-- DIM PRODUIT
-- =========================================================
CREATE TABLE gold.dim_produit (
    id_produit INT IDENTITY(1,1) PRIMARY KEY,

    canal_commande VARCHAR(100),
    certification_exigee VARCHAR(100),
    conditions_paiement VARCHAR(100)
);

-- =========================================================
-- DIM DATE
-- =========================================================
CREATE TABLE gold.dim_date (
    id_date INT PRIMARY KEY,

    full_date DATE NOT NULL,

    annee INT NOT NULL,
    trimestre INT NOT NULL,
    mois INT NOT NULL,
    jour INT NOT NULL,

    nom_mois VARCHAR(20),
    nom_jour VARCHAR(20)
);

-- =========================================================
-- FACT COMMANDES
-- =========================================================
CREATE TABLE gold.fact_commandes (
    id_fact BIGINT IDENTITY(1,1) PRIMARY KEY,

    id_client INT NOT NULL,
    id_region INT NOT NULL,
    id_produit INT NOT NULL,
    id_date INT NOT NULL,

    ca_annuel_eur DECIMAL(18,2),
    nb_commandes_12m INT,
    revenue DECIMAL(18,2),
    quantity INT,

    derniere_commande DATE,

    FOREIGN KEY (id_client)
        REFERENCES gold.dim_client(id_client),

    FOREIGN KEY (id_region)
        REFERENCES gold.dim_region(id_region),

    FOREIGN KEY (id_produit)
        REFERENCES gold.dim_produit(id_produit),

    FOREIGN KEY (id_date)
        REFERENCES gold.dim_date(id_date)
);

-- =========================================================
-- INSERT DIM CLIENT
-- =========================================================
INSERT INTO gold.dim_client (
    client_code,
    raison_sociale,
    segment,
    contact_nom,
    contact_email,
    telephone,
    statut_compte,
    commercial_ref,
    score_fidelite,
    date_creation_compte
)
SELECT DISTINCT
    client_id,
    raison_sociale,
    segment,
    contact_nom,
    contact_email,
    telephone,
    statut_compte,
    commercial_ref,
    score_fidelite,
    date_creation_compte
FROM silver.crm_clients;

-- =========================================================
-- INSERT DIM REGION
-- =========================================================
INSERT INTO gold.dim_region (
    pays,
    region,
    site_rattachement,
    ville_rattachement
)
SELECT DISTINCT
    pays,
    region_livraison,
    site_rattachement,
    ville_rattachement
FROM silver.crm_clients;

-- =========================================================
-- INSERT DIM PRODUIT
-- =========================================================
INSERT INTO gold.dim_produit (
    canal_commande,
    certification_exigee,
    conditions_paiement
)
SELECT DISTINCT
    canal_commande,
    certif_exigee,
    conditions_paiement
FROM silver.crm_clients;

-- =========================================================
-- INSERT DIM DATE
-- =========================================================
INSERT INTO gold.dim_date (
    id_date,
    full_date,
    annee,
    trimestre,
    mois,
    jour,
    nom_mois,
    nom_jour
)
SELECT DISTINCT

    CONVERT(
        INT,
        FORMAT(CAST(date_creation_compte AS DATE), 'yyyyMMdd')
    ),

    CAST(date_creation_compte AS DATE),

    YEAR(CAST(date_creation_compte AS DATE)),

    DATEPART(
        QUARTER,
        CAST(date_creation_compte AS DATE)
    ),

    MONTH(CAST(date_creation_compte AS DATE)),

    DAY(CAST(date_creation_compte AS DATE)),

    DATENAME(
        MONTH,
        CAST(date_creation_compte AS DATE)
    ),

    DATENAME(
        WEEKDAY,
        CAST(date_creation_compte AS DATE)
    )

FROM silver.crm_clients

WHERE date_creation_compte IS NOT NULL;

-- =========================================================
-- INSERT FACT COMMANDES
-- =========================================================
INSERT INTO gold.fact_commandes (
    id_client,
    id_region,
    id_produit,
    id_date,

    ca_annuel_eur,
    nb_commandes_12m,
    revenue,
    quantity,

    derniere_commande
)
SELECT
    dc.id_client,
    dr.id_region,
    dp.id_produit,

   FORMAT(CAST(s.date_creation_compte AS DATE), 'yyyyMMdd'),

    s.ca_annuel_eur,

    s.nb_commandes_12m,

    s.ca_annuel_eur,

    s.nb_commandes_12m,

    s.derniere_commande

FROM silver.crm_clients s

INNER JOIN gold.dim_client dc
    ON s.client_id = dc.client_code

INNER JOIN gold.dim_region dr
    ON s.pays = dr.pays
    AND s.region_livraison = dr.region
    AND s.site_rattachement = dr.site_rattachement
    AND s.ville_rattachement = dr.ville_rattachement

INNER JOIN gold.dim_produit dp
    ON s.canal_commande = dp.canal_commande
    AND s.certif_exigee = dp.certification_exigee
    AND s.conditions_paiement = dp.conditions_paiement;
