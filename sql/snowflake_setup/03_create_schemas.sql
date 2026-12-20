USE DATABASE CDEBITE_DW;

-- Raw source data
CREATE SCHEMA IF NOT EXISTS RAW
    COMMENT = 'Source data loaded into the Snowflake warehouse';

-- Initial cleaning and standardisation
CREATE SCHEMA IF NOT EXISTS STAGING
    COMMENT = 'Initial data cleaning and standardisation using dbt';

-- Cleaned, deduplicated and integrated datasets
CREATE SCHEMA IF NOT EXISTS SILVER
    COMMENT = 'Cleaned, deduplicated and integrated datasets';

-- Business-ready analytical datasets
CREATE SCHEMA IF NOT EXISTS GOLD
    COMMENT = 'Business-ready dimensional models and analytical datasets';