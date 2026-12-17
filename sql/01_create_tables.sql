
USE social_housing;

DROP VIEW  IF EXISTS vw_housing_pressure;
DROP TABLE IF EXISTS fact_waiting_list, fact_social_stock, fact_affordable_supply,
                     fact_population, fact_homelessness, dim_local_authority;

CREATE TABLE dim_local_authority (
    la_code      VARCHAR(9)   NOT NULL PRIMARY KEY,
    la_name      VARCHAR(100) NOT NULL,
    region_code  VARCHAR(9)   NOT NULL,
    region_name  VARCHAR(50)  NOT NULL,
    la_type      VARCHAR(30)  NOT NULL
);

-- Households on the housing register at 31 March of [year]
CREATE TABLE fact_waiting_list (
    la_code VARCHAR(9) NOT NULL,
    year    INT        NOT NULL,
    households_on_waiting_list INT NULL,
    PRIMARY KEY (la_code, year),
    FOREIGN KEY (la_code) REFERENCES dim_local_authority(la_code)
);

-- Dwelling stock at 31 March of [year]
CREATE TABLE fact_social_stock (
    la_code VARCHAR(9) NOT NULL,
    year    INT        NOT NULL,
    la_owned_stock     INT NULL,
    prp_stock          INT NULL,   -- housing associations (private registered providers)
    social_stock_total INT NULL,
    total_dwellings    INT NULL,
    social_stock_pct   DECIMAL(5,2) NULL,
    PRIMARY KEY (la_code, year),
    FOREIGN KEY (la_code) REFERENCES dim_local_authority(la_code)
);

-- Affordable homes completed in the financial year ending March [year]
CREATE TABLE fact_affordable_supply (
    la_code VARCHAR(9) NOT NULL,
    year    INT        NOT NULL,
    financial_year VARCHAR(7) NOT NULL,
    affordable_completions_total           INT NOT NULL,
    social_and_affordable_rent_completions INT NOT NULL,
    social_rent_completions                INT NOT NULL,
    affordable_rent_completions            INT NOT NULL,
    intermediate_rent_completions          INT NOT NULL,
    affordable_ownership_completions       INT NOT NULL,
    unknown_tenure_completions             INT NOT NULL,
    PRIMARY KEY (la_code, year),
    FOREIGN KEY (la_code) REFERENCES dim_local_authority(la_code)
);

-- ONS mid-year population estimate for [year]
CREATE TABLE fact_population (
    la_code VARCHAR(9) NOT NULL,
    year    INT        NOT NULL,
    population INT NULL,
    PRIMARY KEY (la_code, year),
    FOREIGN KEY (la_code) REFERENCES dim_local_authority(la_code)
);

-- Homelessness assessments in the financial year ending March [year];
-- temporary accommodation is the snapshot at 31 March [year]
CREATE TABLE fact_homelessness (
    la_code VARCHAR(9) NOT NULL,
    year    INT        NOT NULL,
    financial_year VARCHAR(7) NOT NULL,
    households_assessed                   INT NULL,
    households_owed_duty                  INT NULL,
    households_in_temporary_accommodation INT NULL,
    PRIMARY KEY (la_code, year),
    FOREIGN KEY (la_code) REFERENCES dim_local_authority(la_code)
);
